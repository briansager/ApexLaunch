--!strict
--[=[
	FiestaController.luau
	Client hub & minigame controller ModuleScript for the Barangay Fiesta Hub ("Laro ng Lahi"):
	- Exported start() invoked once by ClientBootstrap.client.luau
	- Free plaza exploration with glowing Entry Pads & Sari-Sari Store pad
	- 4 playable 3D traditional Filipino minigames:
	  1. Palo Sebo (greased bamboo pole climb)
	  2. Tumbang Preso (aim & launch 3D Tsinelas at the silver tin can)
	  3. Luksong Tinik (timed running jump over rising hurdle bar)
	  4. Hampas Palayok (pendulum clay pot swing & smash)
]=]

local ContextActionService = game:GetService("ContextActionService")
local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local GameConfig = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("GameConfig"))
local FiestaHUD = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("FiestaHUD"))

type MinigameId = GameConfig.MinigameId
type ShopItemId = GameConfig.ShopItemId
type GachaCrateId = GameConfig.GachaCrateId
type TrophyId = GameConfig.TrophyId

type SavedMovementState = {
	walkSpeed: number,
	jumpPower: number,
	jumpHeight: number,
	useJumpPower: boolean,
	autoRotate: boolean,
	cameraOffset: Vector3,
}

type FullBodyPose = {
	waist: Vector3?,         -- (pitch, yaw, roll) radians: -pitch leans forward, +pitch arches back
	neck: Vector3?,          -- (pitch, yaw, roll) radians
	rightShoulder: Vector3?, -- (pitch, yaw, roll) radians: +pitch raises forward/up, -roll flares right
	leftShoulder: Vector3?,  -- (pitch, yaw, roll) radians: +pitch raises forward/up, +roll flares left
	rightHip: Vector3?,      -- (pitch, yaw, roll) radians: +pitch lifts leg forward
	leftHip: Vector3?,       -- (pitch, yaw, roll) radians: +pitch lifts leg forward
	rightKnee: Vector3?,     -- (pitch, yaw, roll) radians: -pitch bends knee back (R15)
	leftKnee: Vector3?,      -- (pitch, yaw, roll) radians: -pitch bends knee back (R15)
	upperBodyOnly: boolean?, -- When true, only overrides shoulders so legs animate normally while walking
}

type ResolvedPose = {
	waist: Vector3,
	neck: Vector3,
	rightShoulder: Vector3,
	leftShoulder: Vector3,
	rightHip: Vector3,
	leftHip: Vector3,
	rightKnee: Vector3,
	leftKnee: Vector3,
}

type RigJoints = {
	character: Model,
	isR15: boolean,
	waist: Motor6D?,
	neck: Motor6D?,
	rightShoulder: Motor6D?,
	leftShoulder: Motor6D?,
	rightHip: Motor6D?,
	leftHip: Motor6D?,
	rightKnee: Motor6D?,
	leftKnee: Motor6D?,
}

local RANGE_ZOOM_MIN = 10
local RANGE_ZOOM_MAX = 48
local RANGE_ARC_SEGMENTS = 15
local DEFAULT_FOV = 70
local BULLET_TIME_DURATION_SEC = 0.35
local RANGE_SCOPED_FOV_MIN = 36
local YARD_POPUP_INTERVAL_SEC = 2.5
local YARD_POPUP_MAX_DIST = 75
local LUKSONG_CAS_ACTION = "FiestaLuksongJump"

local activeVfxFolder: Folder? = nil

local function formatPhp(amount: number): string
	local cfg = GameConfig :: any
	if type(cfg.formatPhp) == "function" then
		return cfg.formatPhp(amount)
	end
	return "Php " .. tostring(math.floor(amount + 0.5))
end

local function formatPhpPerSec(amount: number): string
	local cfg = GameConfig :: any
	if type(cfg.formatPhpPerSec) == "function" then
		return cfg.formatPhpPerSec(amount)
	end
	return formatPhp(amount) .. "/s"
end

local function getGearDefSafe(gearId: string?): any
	if not gearId or gearId == "" then
		return nil
	end
	local cfg = GameConfig :: any
	if type(cfg.getGear) == "function" then
		return cfg.getGear(gearId)
	end
	if type(cfg.Gear) == "table" then
		return cfg.Gear[gearId]
	end
	return nil
end

local function getSizeTierSafe(sizeTierId: string?): any
	local cfg = GameConfig :: any
	if type(cfg.getSizeTier) == "function" then
		local found = cfg.getSizeTier(sizeTierId or "Normal")
		if found then
			return found
		end
	end
	if type(cfg.SizeTiers) == "table" then
		return cfg.SizeTiers[sizeTierId or "Normal"] or cfg.SizeTiers.Normal
	end
	return {
		id = sizeTierId or "Normal",
		label = string.upper(sizeTierId or "Normal"),
		mult = 1.0,
		scale = 1.0,
		oddsText = "1 in 6",
		color = GameConfig.Colors.SunYellow,
	}
end

local function getBiomeForDistSafe(distStuds: number): any
	local cfg = GameConfig :: any
	if type(cfg.getBiomeForDist) == "function" then
		local b = cfg.getBiomeForDist(distStuds)
		if b then
			return b
		end
	end
	return GameConfig.getRangeZone(distStuds)
end

local function getNextBiomeSafe(maxRangeStuds: number): (string, number)
	local cfg = GameConfig :: any
	if type(cfg.getNextBiome) == "function" then
		local nb = cfg.getNextBiome(maxRangeStuds)
		if type(nb) == "table" then
			return tostring(nb.name or "MAX BIOME"), tonumber(nb.requiredRange or nb.minDist) or maxRangeStuds
		end
		return "MAX BIOME", maxRangeStuds
	end
	for _, z in ipairs(GameConfig.OpenRange.Zones) do
		if maxRangeStuds < z.minDist then
			return z.name, z.minDist
		end
	end
	return "Celestial Peak", 220
end

local function getDummyStageSafe(stage: number): any
	local cfg = GameConfig :: any
	if type(cfg.getDummyStage) == "function" then
		local d = cfg.getDummyStage(stage)
		if d then
			return d
		end
	end
	if type(cfg.DummyStages) == "table" then
		return cfg.DummyStages[stage] or cfg.DummyStages[1]
	end
	return {
		stage = stage,
		name = "Bamboo Dummy",
		cost = 0,
		gainPerShot = GameConfig.ZoneGeometry.TrainingCorner.AutoGainPerThrow,
	}
end

local function getLiveReachMultiplier(statsMap: { [string]: any }?, gameId: string): number
	local entry = if statsMap then statsMap[gameId] else nil
	local statVal = if type(entry) == "table" then (tonumber(entry.statValue) or 0) else 0
	local cfg = GameConfig :: any
	if type(cfg.getGameReachMultiplier) == "function" then
		local mult = cfg.getGameReachMultiplier(gameId, statVal)
		if type(mult) == "number" and mult > 0 then
			return mult
		end
	end
	if type(entry) == "table" and type(entry.reachMult) == "number" and entry.reachMult > 0 then
		return entry.reachMult
	end
	return 1.0
end

local function getPaloSummitTargetHeight(poleHeight: number, reachMult: number): number
	local tierTarget = 32
	if reachMult >= 1.70 then
		tierTarget = 46
	elseif reachMult >= 1.48 then
		tierTarget = 44
	elseif reachMult >= 1.30 then
		tierTarget = 40
	elseif reachMult >= 1.12 then
		tierTarget = 36
	end
	return math.clamp(tierTarget, 24, math.max(24, poleHeight))
end

local function waitRemoteEvent(folder: Instance, name: string): RemoteEvent?
	local found = folder:FindFirstChild(name) or folder:WaitForChild(name, 8)
	if found and found:IsA("RemoteEvent") then
		return found
	end
	return nil
end

local function isShiftLockActive(): boolean
	return UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter
end

local function getHorizontalSteerInput(): number
	local steer = 0
	if UserInputService:IsKeyDown(Enum.KeyCode.Left) or UserInputService:IsKeyDown(Enum.KeyCode.A) then
		steer -= 1
	end
	if UserInputService:IsKeyDown(Enum.KeyCode.Right) or UserInputService:IsKeyDown(Enum.KeyCode.D) then
		steer += 1
	end
	return steer
end

local function computeSafeCameraCFrame(focusPos: Vector3, desiredCamPos: Vector3, char: Model?): CFrame
	local floorMinY = GameConfig.Plaza.FloorTopY + 2.5
	local clampedDesired = Vector3.new(desiredCamPos.X, math.max(floorMinY, desiredCamPos.Y), desiredCamPos.Z)
	local offset = clampedDesired - focusPos
	local dist = offset.Magnitude
	if dist < 0.5 then
		return CFrame.lookAt(focusPos + Vector3.new(0, 4, 10), focusPos)
	end

	local rayParams = RaycastParams.new()
	local world = Workspace:FindFirstChild("BarangayWorld")
	if world then
		rayParams.FilterType = Enum.RaycastFilterType.Include
		rayParams.FilterDescendantsInstances = { world }
	else
		local excludeList: { Instance } = {}
		if char then
			table.insert(excludeList, char)
		end
		if activeVfxFolder then
			table.insert(excludeList, activeVfxFolder)
		end
		rayParams.FilterType = Enum.RaycastFilterType.Exclude
		rayParams.FilterDescendantsInstances = excludeList
	end

	local hit = Workspace:Raycast(focusPos, offset, rayParams)
	if not hit then
		return CFrame.lookAt(clampedDesired, focusPos)
	end

	local bestPos = focusPos + offset.Unit * math.max(3.5, hit.Distance - 1.4)
	local bestClearance = math.max(3.5, hit.Distance - 1.4)

	-- If a pillar, pole, or spectator sits close behind the player, test elevated / angled alternatives
	if bestClearance < 6.0 then
		local candidates = {
			focusPos + (CFrame.Angles(0, math.rad(26), 0):VectorToWorldSpace(offset)) + Vector3.new(0, 1.5, 0),
			focusPos + (CFrame.Angles(0, math.rad(-26), 0):VectorToWorldSpace(offset)) + Vector3.new(0, 1.5, 0),
			clampedDesired + Vector3.new(0, 4.2, 0),
		}
		for _, cand in ipairs(candidates) do
			local cPos = Vector3.new(cand.X, math.max(floorMinY, cand.Y), cand.Z)
			local cOff = cPos - focusPos
			local cHit = Workspace:Raycast(focusPos, cOff, rayParams)
			if not cHit then
				return CFrame.lookAt(cPos, focusPos)
			end
			local cClear = math.max(3.5, cHit.Distance - 1.4)
			if cClear > bestClearance then
				bestClearance = cClear
				bestPos = focusPos + cOff.Unit * cClear
			end
		end
	end

	bestPos = Vector3.new(bestPos.X, math.max(floorMinY, bestPos.Y), bestPos.Z)
	return CFrame.lookAt(bestPos, focusPos)
end

local function isScopeDecoration(guiObj: GuiObject, rootGui: Instance): boolean
	local cur: Instance? = guiObj
	while cur and cur ~= rootGui do
		local n = cur.Name
		if n == "TiradorScopeOverlay" or n == "ScopeLensRing" or n == "FiestaTeleportFlash" then
			return true
		end
		cur = cur.Parent
	end
	return false
end

local function frameInitialThirdPersonCamera(
	camera: Camera?,
	hum: Humanoid,
	initialOffset: Vector3,
	initialCFrame: CFrame,
	charOverride: Model?
)
	hum.CameraOffset = initialOffset
	if not camera then
		return
	end
	local char: Model? = charOverride
	if not char and hum.Parent and hum.Parent:IsA("Model") then
		char = hum.Parent
	end
	local hrpInst = if char then char:FindFirstChild("HumanoidRootPart") else nil
	local focusPos = if hrpInst and hrpInst:IsA("BasePart")
		then (hrpInst.Position + Vector3.new(0, 2.2, 0))
		else (initialCFrame.Position + initialCFrame.LookVector * 12)
	local safeCF = computeSafeCameraCFrame(focusPos, initialCFrame.Position, char)
	camera.CameraType = Enum.CameraType.Custom
	camera.CameraSubject = hum
	camera.FieldOfView = DEFAULT_FOV
	camera.CFrame = safeCF
end

local function spawnBurst(origin: Vector3, count: number, colors: { Color3 }, speed: number, pieceScale: number?, lifetime: number?)
	local s = pieceScale or 0.85
	local life = lifetime or 1.4
	local parentContainer: Instance = activeVfxFolder or Workspace
	for i = 1, count do
		local piece = Instance.new("Part")
		piece.Name = "FiestaBurst"
		piece.Size = Vector3.new(s, s, s)
		piece.Color = colors[((i - 1) % #colors) + 1]
		piece.Material = Enum.Material.Neon
		piece.CanCollide = false
		piece.Anchored = false
		piece.CFrame = CFrame.new(origin)
		local angle = (i / count) * math.pi * 2
		local vx = math.cos(angle) * speed * (0.6 + (i % 3) * 0.25)
		local vz = math.sin(angle) * speed * (0.6 + (i % 3) * 0.25)
		local vy = speed * (0.8 + (i % 4) * 0.25)
		piece.AssemblyLinearVelocity = Vector3.new(vx, vy, vz)
		piece.AssemblyAngularVelocity = Vector3.new(8, 10, 6)
		piece.Parent = parentContainer
		Debris:AddItem(piece, life)
	end
end

local function spawnAirRing(origin: Vector3, color: Color3, startDiameter: number, endDiameter: number, durationOverride: number?)
	local duration = durationOverride or 0.38
	local ring = Instance.new("Part")
	ring.Name = "FiestaAirRing"
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.4, startDiameter, startDiameter)
	ring.Color = color
	ring.Material = Enum.Material.Neon
	ring.Transparency = 0.15
	ring.Anchored = true
	ring.CanCollide = false
	ring.CFrame = CFrame.new(origin) * CFrame.Angles(0, 0, math.pi / 2)
	ring.Parent = activeVfxFolder or Workspace
	Debris:AddItem(ring, duration + 0.1)

	task.spawn(function()
		local elapsed = 0
		while elapsed < duration and ring.Parent do
			local dt = RunService.RenderStepped:Wait()
			elapsed += dt
			local t = math.clamp(elapsed / duration, 0, 1)
			local d = startDiameter + (endDiameter - startDiameter) * t
			ring.Size = Vector3.new(0.4, d, d)
			ring.Transparency = 0.15 + t * 0.85
		end
	end)
end

local function getWorldBoothPart(boothName: string, partName: string): BasePart?
	local world = Workspace:FindFirstChild("BarangayWorld")
	if not world then
		return nil
	end
	local booth = world:FindFirstChild(boothName)
	if not booth then
		return nil
	end
	local part = booth:FindFirstChild(partName)
	if part and part:IsA("BasePart") then
		return part
	end
	return nil
end

local function verifyPaloSeboBooth(): BasePart?
	local pole = getWorldBoothPart("PaloSebo", "BambooPole")
	local flag = getWorldBoothPart("PaloSebo", "SummitFlag")
	local pad = getWorldBoothPart("PaloSebo", "EntryPad")
	if not pole or not flag or not pad then
		warn(
			string.format(
				"[FiestaController] Cannot start Palo Sebo: missing physical booth parts in Workspace.BarangayWorld.PaloSebo (BambooPole=%s, SummitFlag=%s, EntryPad=%s)",
				tostring(pole ~= nil),
				tostring(flag ~= nil),
				tostring(pad ~= nil)
			)
		)
		return nil
	end
	return pole
end

local function verifyMinigameBooth(id: MinigameId): boolean
	if id == "PaloSebo" then
		return verifyPaloSeboBooth() ~= nil
	elseif id == "TumbangPreso" then
		local can = getWorldBoothPart("TumbangPreso", "TinCan")
		local pad = getWorldBoothPart("TumbangPreso", "EntryPad")
		if not can or not pad then
			warn("[FiestaController] Cannot start Tumbang Preso: missing TinCan or EntryPad in Workspace.BarangayWorld.TumbangPreso")
			return false
		end
		return true
	elseif id == "LuksongTinik" then
		local bar = getWorldBoothPart("LuksongTinik", "JumpBar")
		local pad = getWorldBoothPart("LuksongTinik", "EntryPad")
		if not bar or not pad then
			warn("[FiestaController] Cannot start Luksong Tinik: missing JumpBar or EntryPad in Workspace.BarangayWorld.LuksongTinik")
			return false
		end
		return true
	elseif id == "HampasPalayok" then
		local pot = getWorldBoothPart("HampasPalayok", "PalayokPot")
		local rope = getWorldBoothPart("HampasPalayok", "PalayokRope")
		local pad = getWorldBoothPart("HampasPalayok", "EntryPad")
		if not pot or not rope or not pad then
			warn("[FiestaController] Cannot start Hampas Palayok: missing PalayokPot/PalayokRope/EntryPad in Workspace.BarangayWorld.HampasPalayok")
			return false
		end
		return true
	end
	return false
end

local function getPalayokArchCF(): CFrame
	local geo = GameConfig.ZoneGeometry.HampasPalayok
	local center = geo.ArchCenterPos
	return CFrame.lookAt(center, Vector3.new(geo.PlayerPos.X, center.Y, geo.PlayerPos.Z))
end

local spawnFloatingTextCue: (worldPos: Vector3, text: string, accentColor: Color3, isPunchy: boolean?) -> ()

local function updatePalayokVisual(angleRad: number, potVisible: boolean, angularVel: number?)
	local pot = getWorldBoothPart("HampasPalayok", "PalayokPot")
	local rope = getWorldBoothPart("HampasPalayok", "PalayokRope")
	local geo = GameConfig.ZoneGeometry.HampasPalayok
	local archCF = getPalayokArchCF()
	local pivot = archCF * Vector3.new(0, geo.ArchHeight, 0)
	local vel = angularVel or 0
	-- Subtle secondary pendulum physics lag & gentle rope twist as the clay pot swings
	local swayLag = math.clamp(-vel * 0.065, -0.26, 0.26)
	local twistYaw = math.sin(angleRad * 2.1) * 0.16 + math.clamp(vel * 0.05, -0.18, 0.18)
	local pitchSway = math.sin(angleRad * 1.6) * 0.07 + math.abs(vel) * 0.025
	local offsetRight = math.sin(angleRad) * geo.RopeLength
	local offsetY = geo.ArchHeight - math.cos(angleRad) * geo.RopeLength
	local potPos = archCF * Vector3.new(offsetRight, offsetY, 0)

	local potOrientation = (archCF - archCF.Position)
		* CFrame.Angles(pitchSway, twistYaw, angleRad + swayLag)
	local potCF = CFrame.new(potPos) * potOrientation
	local ropeAttachPos = potCF:PointToWorldSpace(Vector3.new(0, 1.05, 0))

	if rope then
		local ropeVec = ropeAttachPos - pivot
		local ropeDist = math.max(0.5, ropeVec.Magnitude)
		rope.Size = Vector3.new(rope.Size.X, ropeDist, rope.Size.Z)
		rope.CFrame = CFrame.lookAt((pivot + ropeAttachPos) * 0.5, ropeAttachPos) * CFrame.Angles(math.pi / 2, 0, 0)
		rope.Transparency = if potVisible then 0 else 1
	end
	if pot then
		pot.CFrame = potCF
		pot.Transparency = if potVisible then 0 else 1
	end
end

local function setLocalFirstPersonHidden(char: Model?, hidden: boolean)
	if not char then
		return
	end
	local mod = if hidden then 1 else 0
	for _, desc in ipairs(char:GetDescendants()) do
		if desc:IsA("BasePart") then
			desc.LocalTransparencyModifier = mod
		end
	end
end

local function buildFirstPersonBatViewmodel(parent: Instance, reachMult: number?): Model
	local rMult = math.clamp(reachMult or 1.0, 1.0, 2.0)
	local lenScale = 1 + (rMult - 1) * 0.55
	local widthScale = 1 + (rMult - 1) * 0.22
	local model = Instance.new("Model")
	model.Name = "FirstPersonPamaloBat"

	local function addBatPart(
		name: string,
		shape: Enum.PartType,
		size: Vector3,
		offset: CFrame,
		color: Color3,
		material: Enum.Material
	): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Shape = shape
		p.Size = size
		p.Color = color
		p.Material = material
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = false
		p.CFrame = offset
		p.Parent = model
		return p
	end

	-- Pivot handle grip at local origin, bat extends upward (+Y) scaled by reachMult
	local grip = addBatPart(
		"HandleGrip",
		Enum.PartType.Cylinder,
		Vector3.new(1.15, 0.24 * widthScale, 0.24 * widthScale),
		CFrame.new(0, 0, 0) * CFrame.Angles(0, 0, math.pi * 0.5),
		Color3.fromRGB(72, 42, 24),
		Enum.Material.Fabric
	)
	-- Wrapped leather grip tape rings & brass ferrules for crisp first-person tactile detail
	for i = 1, 5 do
		local wrapY = -0.42 + (i - 1) * 0.21
		local wrapColor = if i % 2 == 0 then Color3.fromRGB(118, 70, 38) else Color3.fromRGB(56, 32, 18)
		addBatPart(
			"GripWrap_" .. tostring(i),
			Enum.PartType.Cylinder,
			Vector3.new(0.09, 0.265 * widthScale, 0.265 * widthScale),
			CFrame.new(0, wrapY, 0) * CFrame.Angles(math.rad(6), 0, math.pi * 0.5),
			wrapColor,
			Enum.Material.Fabric
		)
	end
	addBatPart(
		"PommelCollar",
		Enum.PartType.Cylinder,
		Vector3.new(0.08, 0.275 * widthScale, 0.275 * widthScale),
		CFrame.new(0, -0.54, 0) * CFrame.Angles(0, 0, math.pi * 0.5),
		Color3.fromRGB(224, 178, 66),
		Enum.Material.Metal
	)
	addBatPart(
		"PommelKnob",
		Enum.PartType.Ball,
		Vector3.new(0.32 * widthScale, 0.32 * widthScale, 0.32 * widthScale),
		CFrame.new(0, -0.62, 0),
		GameConfig.Colors.WarmWood,
		Enum.Material.Wood
	)
	addBatPart(
		"GripTopCollar",
		Enum.PartType.Cylinder,
		Vector3.new(0.09, 0.28 * widthScale, 0.28 * widthScale),
		CFrame.new(0, 0.54, 0) * CFrame.Angles(0, 0, math.pi * 0.5),
		Color3.fromRGB(224, 178, 66),
		Enum.Material.Metal
	)
	local neckLen = 0.95 * lenScale
	local neckCenterY = 0.50 + neckLen * 0.5
	addBatPart(
		"BatNeck",
		Enum.PartType.Cylinder,
		Vector3.new(neckLen, 0.28 * widthScale, 0.28 * widthScale),
		CFrame.new(0, neckCenterY, 0) * CFrame.Angles(0, 0, math.pi * 0.5),
		GameConfig.Colors.WarmWood,
		Enum.Material.Wood
	)
	local barrelLen = 2.05 * lenScale
	local barrelCenterY = neckCenterY + neckLen * 0.5 + barrelLen * 0.44
	local barrel = addBatPart(
		"BatBarrel",
		Enum.PartType.Cylinder,
		Vector3.new(barrelLen, 0.44 * widthScale, 0.44 * widthScale),
		CFrame.new(0, barrelCenterY, 0) * CFrame.Angles(0, 0, math.pi * 0.5),
		GameConfig.Colors.WarmWood,
		Enum.Material.Wood
	)
	-- Handcrafted wood-grain slats along the barrel
	local grainOffsets = {
		{ ang = 0, color = Color3.fromRGB(132, 82, 42) },
		{ ang = math.pi * 0.5, color = Color3.fromRGB(156, 102, 54) },
		{ ang = math.pi, color = Color3.fromRGB(122, 74, 36) },
		{ ang = math.pi * 1.5, color = Color3.fromRGB(148, 94, 48) },
	}
	for idx, g in ipairs(grainOffsets) do
		local gx = math.cos(g.ang) * (0.215 * widthScale)
		local gz = math.sin(g.ang) * (0.215 * widthScale)
		addBatPart(
			"WoodGrain_" .. tostring(idx),
			Enum.PartType.Block,
			Vector3.new(0.035 * widthScale, barrelLen * 0.86, 0.055 * widthScale),
			CFrame.new(gx, barrelCenterY, gz) * CFrame.Angles(0, -g.ang, 0),
			g.color,
			Enum.Material.WoodPlanks
		)
	end
	local tipY = barrelCenterY + barrelLen * 0.49
	addBatPart(
		"BatTip",
		Enum.PartType.Ball,
		Vector3.new(0.44 * widthScale, 0.44 * widthScale, 0.44 * widthScale),
		CFrame.new(0, tipY, 0),
		GameConfig.Colors.WarmWood,
		Enum.Material.Wood
	)
	addBatPart(
		"FiestaBandRed",
		Enum.PartType.Cylinder,
		Vector3.new(0.22 * lenScale, 0.46 * widthScale, 0.46 * widthScale),
		CFrame.new(0, barrelCenterY + barrelLen * 0.24, 0) * CFrame.Angles(0, 0, math.pi * 0.5),
		GameConfig.Colors.FiestaRed,
		Enum.Material.SmoothPlastic
	)
	addBatPart(
		"FiestaBandGold",
		Enum.PartType.Cylinder,
		Vector3.new(0.16 * lenScale, 0.465 * widthScale, 0.465 * widthScale),
		CFrame.new(0, barrelCenterY + barrelLen * 0.13, 0) * CFrame.Angles(0, 0, math.pi * 0.5),
		GameConfig.Colors.SunYellow,
		Enum.Material.SmoothPlastic
	)

	-- Attached swing smear ribbon trail along barrel-to-tip (toggled during whip swing)
	local smearAtt0 = Instance.new("Attachment")
	smearAtt0.Name = "SmearBase"
	smearAtt0.Position = Vector3.new(-barrelLen * 0.18, 0, 0)
	smearAtt0.Parent = barrel
	local smearAtt1 = Instance.new("Attachment")
	smearAtt1.Name = "SmearTip"
	smearAtt1.Position = Vector3.new(barrelLen * 0.54, 0, 0)
	smearAtt1.Parent = barrel
	local smearTrail = Instance.new("Trail")
	smearTrail.Name = "BatSmearTrail"
	smearTrail.Attachment0 = smearAtt0
	smearTrail.Attachment1 = smearAtt1
	smearTrail.Lifetime = 0.16
	smearTrail.LightEmission = 0.9
	smearTrail.FaceCamera = true
	smearTrail.WidthScale = NumberSequence.new(1.0, 0.1)
	smearTrail.Color = ColorSequence.new(GameConfig.Colors.SunYellow, GameConfig.Colors.Cream)
	smearTrail.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.12),
		NumberSequenceKeypoint.new(0.55, 0.45),
		NumberSequenceKeypoint.new(1, 1),
	})
	smearTrail.Enabled = false
	smearTrail.Parent = barrel

	model.PrimaryPart = grip
	model.Parent = parent
	return model
end

local function spawnBatSwingSmearArc(fpCF: CFrame, reachMult: number?)
	local parentContainer: Instance = activeVfxFolder or Workspace
	local rScale = math.clamp(reachMult or 1.0, 1.0, 1.8)
	local smearHolder = Instance.new("Folder")
	smearHolder.Name = "BatSwingSmearArc"
	smearHolder.Parent = parentContainer
	Debris:AddItem(smearHolder, 0.28)

	local segCount = 6
	local segs: { Part } = {}
	for i = 1, segCount do
		local t = (i - 1) / (segCount - 1)
		local seg = Instance.new("Part")
		seg.Name = "SmearSeg_" .. tostring(i)
		seg.Size = Vector3.new(0.72 * rScale, 0.14 + math.sin(t * math.pi) * 0.22, 0.12)
		seg.Color = if i % 2 == 0 then GameConfig.Colors.SunYellow else GameConfig.Colors.Cream
		seg.Material = Enum.Material.Neon
		seg.Transparency = 0.22 + math.abs(t - 0.5) * 0.42
		seg.Anchored = true
		seg.CanCollide = false
		seg.CanTouch = false
		seg.CanQuery = false
		seg.CastShadow = false
		local arcX = 1.65 - t * 3.25
		local arcY = -0.32 - math.sin(t * math.pi) * 0.28
		local arcZ = -2.55 - math.sin(t * math.pi) * 0.55
		local yaw = math.rad(-26 + t * 52)
		seg.CFrame = fpCF * CFrame.new(arcX, arcY, arcZ) * CFrame.Angles(math.rad(10), yaw, math.rad(-14 + t * 28))
		seg.Parent = smearHolder
		segs[i] = seg
	end

	task.spawn(function()
		local elapsed = 0
		local dur = 0.20
		while elapsed < dur and smearHolder.Parent do
			local dt = RunService.RenderStepped:Wait()
			elapsed += dt
			local alpha = math.clamp(elapsed / dur, 0, 1)
			for idx, seg in ipairs(segs) do
				if seg.Parent then
					local baseT = 0.22 + math.abs(((idx - 1) / (segCount - 1)) - 0.5) * 0.42
					seg.Transparency = math.clamp(baseT + alpha * (1 - baseT), 0, 1)
				end
			end
		end
	end)
end

local function spawnPalayokShatterVFX(potPos: Vector3, reachMult: number?)
	local parentContainer: Instance = activeVfxFolder or Workspace
	local spreadScale = math.clamp(reachMult or 1.0, 1.0, 2.0)
	local clayColors = {
		Color3.fromRGB(194, 96, 46),
		Color3.fromRGB(168, 78, 36),
		Color3.fromRGB(214, 118, 62),
		Color3.fromRGB(145, 66, 30),
	}
	-- Clay dust cloud burst right at the shattered pot
	local dustAnchor = Instance.new("Part")
	dustAnchor.Name = "PalayokClayDust"
	dustAnchor.Size = Vector3.new(0.4, 0.4, 0.4)
	dustAnchor.Transparency = 1
	dustAnchor.Anchored = true
	dustAnchor.CanCollide = false
	dustAnchor.CanTouch = false
	dustAnchor.CanQuery = false
	dustAnchor.CFrame = CFrame.new(potPos)
	dustAnchor.Parent = parentContainer
	local clayEmitter = Instance.new("ParticleEmitter")
	clayEmitter.Rate = 0
	clayEmitter.Lifetime = NumberRange.new(0.28, 0.58)
	clayEmitter.Speed = NumberRange.new(9, 20)
	clayEmitter.SpreadAngle = Vector2.new(180, 180)
	clayEmitter.Drag = 3.5
	clayEmitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.55),
		NumberSequenceKeypoint.new(0.5, 1.35),
		NumberSequenceKeypoint.new(1, 0.1),
	})
	clayEmitter.Color = ColorSequence.new(Color3.fromRGB(212, 124, 68), Color3.fromRGB(148, 86, 48))
	clayEmitter.Transparency = NumberSequence.new(0.18, 1)
	clayEmitter.Parent = dustAnchor
	clayEmitter:Emit(18)
	Debris:AddItem(dustAnchor, 0.75)

	-- Flying 3D terracotta shards
	for i = 1, 16 do
		local shard = Instance.new("Part")
		shard.Name = "TerracottaShard"
		local sx = 0.65 + (i % 3) * 0.28
		local sy = 0.22 + (i % 2) * 0.12
		local sz = 0.55 + ((i + 1) % 3) * 0.24
		shard.Size = Vector3.new(sx, sy, sz)
		shard.Color = clayColors[((i - 1) % #clayColors) + 1]
		shard.Material = Enum.Material.Slate
		shard.CanCollide = false
		shard.Anchored = false
		local angle = (i / 16) * math.pi * 2 + (i % 2) * 0.2
		local elev = 0.35 + (i % 4) * 0.22
		local spd = (20 + (i % 4) * 6.5) * spreadScale
		shard.CFrame = CFrame.new(potPos + Vector3.new(math.cos(angle) * 0.8 * spreadScale, (i % 3 - 1) * 0.5, math.sin(angle) * 0.8 * spreadScale))
			* CFrame.Angles(angle, elev, i * 0.7)
		shard.AssemblyLinearVelocity = Vector3.new(math.cos(angle) * spd, spd * elev + 8, math.sin(angle) * spd)
		shard.AssemblyAngularVelocity = Vector3.new(12 + (i % 5) * 3, -14 + (i % 3) * 7, 11)
		shard.Parent = parentContainer
		Debris:AddItem(shard, 1.35)
	end

	-- Spinning gold barya coin shower pouring out of the broken Palayok
	for i = 1, 12 do
		local coin = Instance.new("Part")
		coin.Name = "PalayokGoldCoin"
		coin.Shape = Enum.PartType.Cylinder
		coin.Size = Vector3.new(0.14, 0.62, 0.62)
		coin.Color = GameConfig.Colors.SunYellow
		coin.Material = Enum.Material.Metal
		coin.CanCollide = false
		coin.Anchored = false
		local angle = (i / 12) * math.pi * 2 + 0.25
		local spd = (10 + (i % 4) * 3.8) * spreadScale
		coin.CFrame = CFrame.new(potPos + Vector3.new(0, 0.25, 0)) * CFrame.Angles(i * 0.6, angle, math.pi * 0.5)
		coin.AssemblyLinearVelocity = Vector3.new(math.cos(angle) * spd, 15 + (i % 3) * 4.5, math.sin(angle) * spd)
		coin.AssemblyAngularVelocity = Vector3.new(18, 22, -16)
		coin.Parent = parentContainer
		Debris:AddItem(coin, 1.55)
	end

	-- Colorful wrapped fiesta candies tumbling out with the coins
	local candyColors = {
		GameConfig.Colors.FiestaRed,
		GameConfig.Colors.SkyBlue,
		GameConfig.Colors.LeafGreen,
		Color3.fromRGB(255, 118, 198),
		Color3.fromRGB(255, 158, 42),
	}
	for i = 1, 10 do
		local candy = Instance.new("Part")
		candy.Name = "PalayokCandy"
		candy.Shape = if i % 2 == 0 then Enum.PartType.Ball else Enum.PartType.Block
		candy.Size = if i % 2 == 0 then Vector3.new(0.46, 0.46, 0.46) else Vector3.new(0.64, 0.34, 0.34)
		candy.Color = candyColors[((i - 1) % #candyColors) + 1]
		candy.Material = Enum.Material.SmoothPlastic
		candy.CanCollide = false
		candy.Anchored = false
		local angle = (i / 10) * math.pi * 2 + 0.45
		local spd = (11 + (i % 3) * 4.2) * spreadScale
		candy.CFrame = CFrame.new(potPos + Vector3.new(0, -0.1, 0)) * CFrame.Angles(i * 0.5, angle, i * 0.9)
		candy.AssemblyLinearVelocity = Vector3.new(math.cos(angle) * spd, 11 + (i % 4) * 3.5, math.sin(angle) * spd)
		candy.AssemblyAngularVelocity = Vector3.new(14, -18, 12)
		candy.Parent = parentContainer
		Debris:AddItem(candy, 1.50)
	end

	-- Bright fiesta confetti burst
	local confettiColors = {
		GameConfig.Colors.SunYellow,
		GameConfig.Colors.FiestaRed,
		GameConfig.Colors.SkyBlue,
		GameConfig.Colors.LeafGreen,
		GameConfig.Colors.White,
	}
	for i = 1, 18 do
		local conf = Instance.new("Part")
		conf.Name = "PalayokConfetti"
		conf.Size = Vector3.new(0.45, 0.08, 0.45)
		conf.Color = confettiColors[((i - 1) % #confettiColors) + 1]
		conf.Material = Enum.Material.Neon
		conf.CanCollide = false
		conf.Anchored = false
		local angle = (i / 18) * math.pi * 2
		local spd = (14 + (i % 5) * 4.5) * spreadScale
		conf.CFrame = CFrame.new(potPos) * CFrame.Angles(i * 0.5, angle, i * 0.3)
		conf.AssemblyLinearVelocity = Vector3.new(math.cos(angle) * spd, (12 + (i % 4) * 5) * (0.85 + 0.15 * spreadScale), math.sin(angle) * spd)
		conf.AssemblyAngularVelocity = Vector3.new(16, 12, -14)
		conf.Parent = parentContainer
		Debris:AddItem(conf, 1.55)
	end
end

local function spawnRangeTurfPuffVFX(impactPos: Vector3)
	local parentContainer: Instance = activeVfxFolder or Workspace
	local turfColors = {
		Color3.fromRGB(134, 96, 58),
		Color3.fromRGB(98, 148, 68),
		Color3.fromRGB(178, 146, 104),
		Color3.fromRGB(112, 82, 48),
	}
	local groundPos = Vector3.new(impactPos.X, math.max(GameConfig.OpenRange.BaseY + 0.15, impactPos.Y), impactPos.Z)
	-- Crisp turf dust puff emitter burst
	local puffAnchor = Instance.new("Part")
	puffAnchor.Name = "RangeTurfDustAnchor"
	puffAnchor.Size = Vector3.new(0.3, 0.3, 0.3)
	puffAnchor.Transparency = 1
	puffAnchor.Anchored = true
	puffAnchor.CanCollide = false
	puffAnchor.CanTouch = false
	puffAnchor.CanQuery = false
	puffAnchor.CFrame = CFrame.new(groundPos + Vector3.new(0, 0.25, 0))
	puffAnchor.Parent = parentContainer
	local dustEmitter = Instance.new("ParticleEmitter")
	dustEmitter.Rate = 0
	dustEmitter.Lifetime = NumberRange.new(0.24, 0.52)
	dustEmitter.Speed = NumberRange.new(5, 13)
	dustEmitter.SpreadAngle = Vector2.new(70, 70)
	dustEmitter.EmissionDirection = Enum.NormalId.Top
	dustEmitter.Drag = 4.2
	dustEmitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.45),
		NumberSequenceKeypoint.new(0.45, 1.15),
		NumberSequenceKeypoint.new(1, 0.1),
	})
	dustEmitter.Color = ColorSequence.new(Color3.fromRGB(186, 152, 106), Color3.fromRGB(118, 154, 78))
	dustEmitter.Transparency = NumberSequence.new(0.15, 1)
	dustEmitter.Parent = puffAnchor
	dustEmitter:Emit(16)
	Debris:AddItem(puffAnchor, 0.65)

	for i = 1, 10 do
		local clod = Instance.new("Part")
		clod.Name = "RangeTurfPuff"
		clod.Shape = if i % 2 == 0 then Enum.PartType.Ball else Enum.PartType.Block
		local sz = 0.38 + (i % 3) * 0.18
		clod.Size = Vector3.new(sz, sz, sz)
		clod.Color = turfColors[((i - 1) % #turfColors) + 1]
		clod.Material = Enum.Material.SmoothPlastic
		clod.CanCollide = false
		clod.Anchored = false
		local angle = (i / 10) * math.pi * 2
		local spd = 6 + (i % 3) * 3.5
		clod.CFrame = CFrame.new(groundPos + Vector3.new(math.cos(angle) * 0.35, 0.2, math.sin(angle) * 0.35))
		clod.AssemblyLinearVelocity = Vector3.new(math.cos(angle) * spd, 7 + (i % 4) * 2.5, math.sin(angle) * spd)
		clod.AssemblyAngularVelocity = Vector3.new(9, 11, 7)
		clod.Parent = parentContainer
		Debris:AddItem(clod, 0.72)
	end
	spawnAirRing(groundPos + Vector3.new(0, 0.12, 0), Color3.fromRGB(178, 146, 104), 0.8, 4.8, 0.30)
	spawnFloatingTextCue(groundPos + Vector3.new(0, 0.6, 0), "MISS!", GameConfig.Colors.FiestaRed, false)
end

local function spawnRangeTargetHitReaction(impactPos: Vector3, targetInst: Instance?, accentColor: Color3)
	local parentContainer: Instance = activeVfxFolder or Workspace
	local groundPos = Vector3.new(impactPos.X, GameConfig.OpenRange.BaseY + 0.2, impactPos.Z)

	-- Double radial impact shockwave rings (ground + target elevation)
	spawnAirRing(groundPos, accentColor, 1.4, 11.5, 0.34)
	spawnAirRing(impactPos, GameConfig.Colors.White, 1.0, 7.6, 0.26)

	-- Crisp radial spark burst on hit
	local sparkAnchor = Instance.new("Part")
	sparkAnchor.Name = "RangeHitSparkBurst"
	sparkAnchor.Size = Vector3.new(0.3, 0.3, 0.3)
	sparkAnchor.Transparency = 1
	sparkAnchor.Anchored = true
	sparkAnchor.CanCollide = false
	sparkAnchor.CanTouch = false
	sparkAnchor.CanQuery = false
	sparkAnchor.CFrame = CFrame.new(impactPos)
	sparkAnchor.Parent = parentContainer
	local sparkEmitter = Instance.new("ParticleEmitter")
	sparkEmitter.Rate = 0
	sparkEmitter.Lifetime = NumberRange.new(0.20, 0.44)
	sparkEmitter.Speed = NumberRange.new(14, 30)
	sparkEmitter.SpreadAngle = Vector2.new(180, 180)
	sparkEmitter.LightEmission = 1
	sparkEmitter.Drag = 3.0
	sparkEmitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.42),
		NumberSequenceKeypoint.new(0.6, 0.22),
		NumberSequenceKeypoint.new(1, 0),
	})
	sparkEmitter.Color = ColorSequence.new(GameConfig.Colors.White, accentColor)
	sparkEmitter.Transparency = NumberSequence.new(0, 1)
	sparkEmitter.Parent = sparkAnchor
	sparkEmitter:Emit(22)
	Debris:AddItem(sparkAnchor, 0.60)

	spawnBurst(impactPos, 8, { accentColor, GameConfig.Colors.SunYellow, GameConfig.Colors.White }, 18, 0.55, 0.58)

	-- Non-destructive target hit flash + spring knockback jolt before Palayok climax drops in
	if targetInst and targetInst.Parent then
		local hl = Instance.new("Highlight")
		hl.Name = "RangeHitFlash"
		hl.Adornee = targetInst
		hl.FillColor = accentColor
		hl.OutlineColor = GameConfig.Colors.White
		hl.FillTransparency = 0.22
		hl.OutlineTransparency = 0.05
		hl.DepthMode = Enum.HighlightDepthMode.Occluded
		hl.Parent = targetInst
		Debris:AddItem(hl, 0.28)

		if targetInst:IsA("Model") and not targetInst:GetAttribute("_HitJolting") then
			targetInst:SetAttribute("_HitJolting", true)
			local origPivot = targetInst:GetPivot()
			task.spawn(function()
				local elapsed = 0
				local dur = 0.24
				while elapsed < dur and targetInst.Parent do
					local dt = RunService.RenderStepped:Wait()
					elapsed += dt
					local t = math.clamp(elapsed / dur, 0, 1)
					local punch = math.sin(t * math.pi) * (1 - t * 0.35)
					targetInst:PivotTo(
						origPivot
							* CFrame.new(0, punch * 0.45, -punch * 1.15)
							* CFrame.Angles(math.rad(-14 * punch), 0, math.rad(7 * punch))
					)
				end
				if targetInst.Parent then
					targetInst:PivotTo(origPivot)
					targetInst:SetAttribute("_HitJolting", nil)
				end
			end)
		elseif targetInst:IsA("BasePart") and targetInst.Anchored and not targetInst:GetAttribute("_HitJolting") then
			targetInst:SetAttribute("_HitJolting", true)
			local origCF = targetInst.CFrame
			task.spawn(function()
				local elapsed = 0
				local dur = 0.24
				while elapsed < dur and targetInst.Parent do
					local dt = RunService.RenderStepped:Wait()
					elapsed += dt
					local t = math.clamp(elapsed / dur, 0, 1)
					local punch = math.sin(t * math.pi) * (1 - t * 0.35)
					targetInst.CFrame = origCF
						* CFrame.new(0, punch * 0.45, -punch * 1.15)
						* CFrame.Angles(math.rad(-14 * punch), 0, math.rad(7 * punch))
				end
				if targetInst.Parent then
					targetInst.CFrame = origCF
					targetInst:SetAttribute("_HitJolting", nil)
				end
			end)
		end
	end
end

local function spawnRangeCometProjectile(
	startPos: Vector3,
	endPos: Vector3,
	accentColor: Color3,
	isGold: boolean,
	durationOverride: number?,
	onArrive: (() -> ())?
)
	local parentContainer: Instance = activeVfxFolder or Workspace
	local primaryColor = if isGold then GameConfig.Colors.SunYellow else accentColor

	local projModel = Instance.new("Model")
	projModel.Name = "RangeCometTsinelas"

	local sole = Instance.new("Part")
	sole.Name = "TsinelasSole"
	sole.Size = Vector3.new(2.75, 0.44, 1.32)
	sole.Color = primaryColor
	sole.Material = Enum.Material.Neon
	sole.Anchored = true
	sole.CanCollide = false
	sole.CanTouch = false
	sole.CanQuery = false
	sole.CFrame = CFrame.new(startPos)
	sole.Parent = projModel
	projModel.PrimaryPart = sole

	-- Crisp V-strap & energy core halo so the spinning tsinelas silhouette pops mid-air
	local strapL = Instance.new("Part")
	strapL.Name = "StrapL"
	strapL.Size = Vector3.new(1.35, 0.22, 0.22)
	strapL.Color = GameConfig.Colors.White
	strapL.Material = Enum.Material.Neon
	strapL.Anchored = true
	strapL.CanCollide = false
	strapL.CanTouch = false
	strapL.CanQuery = false
	strapL.Parent = projModel

	local strapR = Instance.new("Part")
	strapR.Name = "StrapR"
	strapR.Size = Vector3.new(1.35, 0.22, 0.22)
	strapR.Color = GameConfig.Colors.White
	strapR.Material = Enum.Material.Neon
	strapR.Anchored = true
	strapR.CanCollide = false
	strapR.CanTouch = false
	strapR.CanQuery = false
	strapR.Parent = projModel

	local coreHalo = Instance.new("Part")
	coreHalo.Name = "CometCoreHalo"
	coreHalo.Shape = Enum.PartType.Ball
	coreHalo.Size = Vector3.new(1.55, 1.55, 1.55)
	coreHalo.Color = primaryColor
	coreHalo.Material = Enum.Material.Neon
	coreHalo.Transparency = 0.55
	coreHalo.Anchored = true
	coreHalo.CanCollide = false
	coreHalo.CanTouch = false
	coreHalo.CanQuery = false
	coreHalo.Parent = projModel

	local light = Instance.new("PointLight")
	light.Color = primaryColor
	light.Brightness = 2.0
	light.Range = 14
	light.Parent = sole

	-- Dual crossed glowing ribbon trails (outer accent + white-hot comet core)
	local attA = Instance.new("Attachment")
	attA.Position = Vector3.new(0, 0.55, -0.65)
	attA.Parent = sole
	local attB = Instance.new("Attachment")
	attB.Position = Vector3.new(0, -0.55, 0.65)
	attB.Parent = sole
	local ribbonOuter = Instance.new("Trail")
	ribbonOuter.Attachment0 = attA
	ribbonOuter.Attachment1 = attB
	ribbonOuter.Lifetime = 0.44
	ribbonOuter.LightEmission = 1
	ribbonOuter.WidthScale = NumberSequence.new(1.25, 0.04)
	ribbonOuter.Color = ColorSequence.new(primaryColor, GameConfig.Colors.White)
	ribbonOuter.Transparency = NumberSequence.new(0.05, 1)
	ribbonOuter.Parent = sole

	local attC = Instance.new("Attachment")
	attC.Position = Vector3.new(0.45, 0, 0)
	attC.Parent = sole
	local attD = Instance.new("Attachment")
	attD.Position = Vector3.new(-0.45, 0, 0)
	attD.Parent = sole
	local ribbonCore = Instance.new("Trail")
	ribbonCore.Attachment0 = attC
	ribbonCore.Attachment1 = attD
	ribbonCore.Lifetime = 0.28
	ribbonCore.LightEmission = 1
	ribbonCore.WidthScale = NumberSequence.new(0.75, 0.02)
	ribbonCore.Color = ColorSequence.new(GameConfig.Colors.White, primaryColor)
	ribbonCore.Transparency = NumberSequence.new(0.0, 1)
	ribbonCore.Parent = sole

	-- Lightweight comet sparkle wake (Rate <= 25)
	local cometSparks = Instance.new("ParticleEmitter")
	cometSparks.Rate = 22
	cometSparks.Lifetime = NumberRange.new(0.14, 0.28)
	cometSparks.Speed = NumberRange.new(2, 6)
	cometSparks.SpreadAngle = Vector2.new(45, 45)
	cometSparks.LightEmission = 1
	cometSparks.Size = NumberSequence.new(0.32, 0)
	cometSparks.Color = ColorSequence.new(GameConfig.Colors.White, primaryColor)
	cometSparks.Transparency = NumberSequence.new(0.1, 1)
	cometSparks.Parent = sole

	projModel.Parent = parentContainer

	local flightDist = (endPos - startPos).Magnitude
	local duration = durationOverride or math.clamp(flightDist / 170, 0.14, 0.42)
	local arcHeight = math.clamp(flightDist * 0.09, 1.8, 10.5)
	Debris:AddItem(projModel, duration + 0.55)

	task.spawn(function()
		local elapsed = 0
		while elapsed < duration and sole.Parent do
			local dt = RunService.RenderStepped:Wait()
			elapsed += dt
			local t = math.clamp(elapsed / duration, 0, 1)
			local arcY = math.sin(t * math.pi) * arcHeight
			local posNow = startPos:Lerp(endPos, t) + Vector3.new(0, arcY, 0)
			local spinCF = CFrame.new(posNow) * CFrame.Angles(math.rad(14), elapsed * 22, math.sin(elapsed * 12) * 0.28)
			sole.CFrame = spinCF
			strapL.CFrame = spinCF * CFrame.new(0.18, 0.30, -0.26) * CFrame.Angles(0, math.rad(24), math.rad(14))
			strapR.CFrame = spinCF * CFrame.new(0.18, 0.30, 0.26) * CFrame.Angles(0, math.rad(-24), math.rad(14))
			coreHalo.CFrame = CFrame.new(posNow)
		end
		if sole.Parent then
			cometSparks.Enabled = false
			sole.Transparency = 1
			strapL.Transparency = 1
			strapR.Transparency = 1
			coreHalo.Transparency = 1
			light.Enabled = false
		end
		if onArrive then
			onArrive()
		end
	end)
end

local function createLuksongWindTrail(parent: Instance, origin: Vector3): Part
	local carrier = Instance.new("Part")
	carrier.Name = "LuksongWindTrailCarrier"
	carrier.Size = Vector3.new(0.4, 0.4, 0.4)
	carrier.Transparency = 1
	carrier.Anchored = true
	carrier.CanCollide = false
	carrier.CanTouch = false
	carrier.CanQuery = false
	carrier.CFrame = CFrame.new(origin)

	local attTop = Instance.new("Attachment")
	attTop.Position = Vector3.new(0, 1.35, 0)
	attTop.Parent = carrier
	local attBot = Instance.new("Attachment")
	attBot.Position = Vector3.new(0, -1.35, 0)
	attBot.Parent = carrier
	local windRibbon = Instance.new("Trail")
	windRibbon.Attachment0 = attTop
	windRibbon.Attachment1 = attBot
	windRibbon.Lifetime = 0.32
	windRibbon.LightEmission = 0.85
	windRibbon.WidthScale = NumberSequence.new(1.0, 0.06)
	windRibbon.Color = ColorSequence.new(GameConfig.Colors.Cream, GameConfig.Colors.SunYellow)
	windRibbon.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.18),
		NumberSequenceKeypoint.new(0.6, 0.55),
		NumberSequenceKeypoint.new(1, 1),
	})
	windRibbon.Parent = carrier

	local wispEmitter = Instance.new("ParticleEmitter")
	wispEmitter.Rate = 20
	wispEmitter.Lifetime = NumberRange.new(0.16, 0.32)
	wispEmitter.Speed = NumberRange.new(3, 8)
	wispEmitter.SpreadAngle = Vector2.new(35, 35)
	wispEmitter.LightEmission = 0.75
	wispEmitter.Size = NumberSequence.new(0.36, 0)
	wispEmitter.Color = ColorSequence.new(GameConfig.Colors.White, GameConfig.Colors.SunYellow)
	wispEmitter.Transparency = NumberSequence.new(0.2, 1)
	wispEmitter.Parent = carrier

	carrier.Parent = parent
	return carrier
end

local function spawnLuksongLandingDust(landPos: Vector3)
	local parentContainer: Instance = activeVfxFolder or Workspace
	spawnAirRing(landPos, GameConfig.Colors.SunYellow, 1.6, 9.5, 0.32)
	spawnAirRing(landPos + Vector3.new(0, 0.12, 0), GameConfig.Colors.Cream, 1.0, 6.2, 0.24)

	local dustAnchor = Instance.new("Part")
	dustAnchor.Name = "LuksongGoldenLandingDust"
	dustAnchor.Size = Vector3.new(0.3, 0.3, 0.3)
	dustAnchor.Transparency = 1
	dustAnchor.Anchored = true
	dustAnchor.CanCollide = false
	dustAnchor.CanTouch = false
	dustAnchor.CanQuery = false
	dustAnchor.CFrame = CFrame.new(landPos)
	dustAnchor.Parent = parentContainer

	local emitter = Instance.new("ParticleEmitter")
	emitter.Rate = 0
	emitter.Lifetime = NumberRange.new(0.26, 0.54)
	emitter.Speed = NumberRange.new(7, 16)
	emitter.SpreadAngle = Vector2.new(78, 78)
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Drag = 3.8
	emitter.LightEmission = 0.45
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.45),
		NumberSequenceKeypoint.new(0.45, 1.10),
		NumberSequenceKeypoint.new(1, 0.08),
	})
	emitter.Color = ColorSequence.new(GameConfig.Colors.SunYellow, Color3.fromRGB(235, 198, 122))
	emitter.Transparency = NumberSequence.new(0.15, 1)
	emitter.Parent = dustAnchor
	emitter:Emit(18)
	Debris:AddItem(dustAnchor, 0.68)

	spawnBurst(landPos + Vector3.new(0, 0.2, 0), 8, { GameConfig.Colors.SunYellow, GameConfig.Colors.Cream }, 12, 0.42, 0.52)
end

local function spawnPaloClimbFrictionVFX(origin: Vector3, isSlide: boolean)
	local parentContainer: Instance = activeVfxFolder or Workspace
	local sparkCount = if isSlide then 3 else 5
	spawnBurst(
		origin,
		sparkCount,
		{ GameConfig.Colors.SunYellow, Color3.fromRGB(255, 148, 36), GameConfig.Colors.White },
		if isSlide then 7 else 11,
		if isSlide then 0.32 else 0.46,
		0.45
	)

	-- Sweat / bamboo-grease glossy droplets flicking outward
	local dropCount = if isSlide then 3 else 5
	for i = 1, dropCount do
		local drop = Instance.new("Part")
		drop.Name = "PaloSweatDrop"
		drop.Shape = Enum.PartType.Ball
		local sz = if isSlide then 0.22 else (0.26 + (i % 2) * 0.10)
		drop.Size = Vector3.new(sz, sz, sz)
		drop.Color = if i % 2 == 0 then Color3.fromRGB(165, 232, 255) else Color3.fromRGB(238, 248, 255)
		drop.Material = Enum.Material.Glass
		drop.Transparency = 0.22
		drop.Anchored = false
		drop.CanCollide = false
		drop.CanTouch = false
		drop.CanQuery = false
		local angle = (i / dropCount) * math.pi * 2 + (os.clock() % 1) * 3.1
		local spd = if isSlide then 5.5 else (8.5 + (i % 3) * 2.2)
		drop.CFrame = CFrame.new(origin + Vector3.new(math.cos(angle) * 0.45, 0.1, math.sin(angle) * 0.45))
		drop.AssemblyLinearVelocity = Vector3.new(math.cos(angle) * spd, if isSlide then 3.5 else 7.5, math.sin(angle) * spd)
		drop.Parent = parentContainer
		Debris:AddItem(drop, 0.55)
	end
end

local function spawnPaloSummitConfetti(summitPos: Vector3)
	local parentContainer: Instance = activeVfxFolder or Workspace
	local palette = {
		GameConfig.Colors.FiestaRed,
		GameConfig.Colors.SunYellow,
		GameConfig.Colors.SkyBlue,
		GameConfig.Colors.LeafGreen,
		GameConfig.Rarities.Mythic.color,
		GameConfig.Colors.White,
	}

	-- Fluttering 3D fiesta confetti shower around the summit prize hoop
	for i = 1, 24 do
		local piece = Instance.new("Part")
		piece.Name = "PaloSummitConfetti"
		piece.Size = Vector3.new(0.55, 0.08, 0.34)
		piece.Color = palette[((i - 1) % #palette) + 1]
		piece.Material = if i % 2 == 0 then Enum.Material.Neon else Enum.Material.SmoothPlastic
		piece.Anchored = false
		piece.CanCollide = false
		piece.CanTouch = false
		piece.CanQuery = false
		local angle = (i / 24) * math.pi * 2
		local spd = 12 + (i % 5) * 4.5
		piece.CFrame = CFrame.new(summitPos) * CFrame.Angles(i * 0.6, angle, i * 0.4)
		piece.AssemblyLinearVelocity = Vector3.new(math.cos(angle) * spd, 16 + (i % 4) * 5.5, math.sin(angle) * spd)
		piece.AssemblyAngularVelocity = Vector3.new(18, -14, 16)
		piece.Parent = parentContainer
		Debris:AddItem(piece, 1.85)
	end

	-- Lightweight celebratory fountain emitter (Rate <= 25)
	local fountainAnchor = Instance.new("Part")
	fountainAnchor.Name = "PaloSummitFountain"
	fountainAnchor.Size = Vector3.new(0.4, 0.4, 0.4)
	fountainAnchor.Transparency = 1
	fountainAnchor.Anchored = true
	fountainAnchor.CanCollide = false
	fountainAnchor.CanTouch = false
	fountainAnchor.CanQuery = false
	fountainAnchor.CFrame = CFrame.new(summitPos)
	fountainAnchor.Parent = parentContainer

	local emitter = Instance.new("ParticleEmitter")
	emitter.Rate = 24
	emitter.Lifetime = NumberRange.new(0.45, 0.90)
	emitter.Speed = NumberRange.new(12, 24)
	emitter.SpreadAngle = Vector2.new(85, 85)
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.LightEmission = 0.8
	emitter.Size = NumberSequence.new(0.42, 0.10)
	emitter.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, GameConfig.Colors.SunYellow),
		ColorSequenceKeypoint.new(0.5, GameConfig.Colors.FiestaRed),
		ColorSequenceKeypoint.new(1, GameConfig.Colors.SkyBlue),
	})
	emitter.Transparency = NumberSequence.new(0, 1)
	emitter.Parent = fountainAnchor
	task.delay(1.15, function()
		if emitter.Parent then
			emitter.Enabled = false
		end
	end)
	Debris:AddItem(fountainAnchor, 2.15)
end

local function makeZeroResolvedPose(): ResolvedPose
	return {
		waist = Vector3.zero,
		neck = Vector3.zero,
		rightShoulder = Vector3.zero,
		leftShoulder = Vector3.zero,
		rightHip = Vector3.zero,
		leftHip = Vector3.zero,
		rightKnee = Vector3.zero,
		leftKnee = Vector3.zero,
	}
end

local function buildJointTransform(
	isR15: boolean,
	role: "waist" | "neck" | "rightShoulder" | "leftShoulder" | "rightHip" | "leftHip" | "rightKnee" | "leftKnee",
	angles: Vector3
): CFrame
	local pitch = angles.X
	local yaw = angles.Y
	local roll = angles.Z
	if isR15 then
		return CFrame.Angles(pitch, yaw, roll)
	end
	-- R6 Motor6D C0 frames are rotated relative to R15; map semantic (pitch, yaw, roll) cleanly
	if role == "waist" or role == "neck" then
		return CFrame.Angles(-pitch, roll, yaw)
	elseif role == "rightShoulder" or role == "rightHip" then
		return CFrame.Angles(-roll, yaw, pitch)
	elseif role == "leftShoulder" or role == "leftHip" then
		return CFrame.Angles(roll, yaw, -pitch)
	end
	return CFrame.Angles(pitch, yaw, roll)
end

local function resetRigTransforms(rig: RigJoints?)
	if not rig or not rig.character.Parent then
		return
	end
	local joints = {
		rig.waist,
		rig.neck,
		rig.rightShoulder,
		rig.leftShoulder,
		rig.rightHip,
		rig.leftHip,
		rig.rightKnee,
		rig.leftKnee,
	}
	for _, joint in ipairs(joints) do
		if joint and joint.Parent then
			joint.Transform = CFrame.identity
		end
	end
end

-- Shared deep pitcher windup -> 0.22s explosive whip-forward follow-through pose (Tumbang Preso & Open Range)
local function buildPitcherThrowPose(isWindup: boolean, progress01: number): FullBodyPose
	local p = math.clamp(progress01, 0, 1)
	if isWindup then
		-- Deep pitcher windup: right arm cocked far back behind head, left arm pointing forward,
		-- torso twisted 45 deg, front (left) leg lifted high!
		local ease = 1 - (1 - p) * (1 - p)
		return {
			waist = Vector3.new(math.rad(14 * ease), math.rad(-45 * ease), math.rad(-12 * ease)),
			neck = Vector3.new(math.rad(6 * ease), math.rad(36 * ease), 0),
			rightShoulder = Vector3.new(math.rad(-118 * ease), math.rad(-20 * ease), math.rad(-30 * ease)),
			leftShoulder = Vector3.new(math.rad(96 * ease), math.rad(14 * ease), math.rad(12 * ease)),
			leftHip = Vector3.new(math.rad(74 * ease), 0, 0),
			leftKnee = Vector3.new(math.rad(-88 * ease), 0, 0),
			rightHip = Vector3.new(math.rad(22 * ease), 0, 0),
			rightKnee = Vector3.new(math.rad(-32 * ease), 0, 0),
		}
	else
		-- Explosive 0.22s whip-forward follow-through + torso lean!
		local whip = 1 - (1 - p) * (1 - p) * (1 - p)
		return {
			waist = Vector3.new(math.rad(14 - 44 * whip), math.rad(-45 + 92 * whip), math.rad(-12 + 28 * whip)),
			neck = Vector3.new(math.rad(18 * whip), math.rad(-30 * whip), 0),
			rightShoulder = Vector3.new(math.rad(-118 + 256 * whip), math.rad(22 * whip), math.rad(-30 + 42 * whip)),
			leftShoulder = Vector3.new(math.rad(96 - 158 * whip), 0, math.rad(12 + 28 * whip)),
			leftHip = Vector3.new(math.rad(74 - 50 * whip), 0, 0),
			leftKnee = Vector3.new(math.rad(-88 + 56 * whip), 0, 0),
			rightHip = Vector3.new(math.rad(22 - 66 * whip), 0, 0),
			rightKnee = Vector3.new(math.rad(-32 - 36 * whip), 0, 0),
		}
	end
end

spawnFloatingTextCue = function(worldPos: Vector3, text: string, accentColor: Color3, isPunchy: boolean?)
	local anchor = Instance.new("Part")
	anchor.Name = "FloatingTextCue"
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CFrame = CFrame.new(worldPos + Vector3.new(0, 2.2, 0))
	anchor.Parent = activeVfxFolder or Workspace
	Debris:AddItem(anchor, 0.9)

	local bb = Instance.new("BillboardGui")
	bb.Size = if isPunchy then UDim2.fromOffset(210, 48) else UDim2.fromOffset(170, 38)
	bb.AlwaysOnTop = true
	bb.Parent = anchor

	local baseTextSize = if isPunchy then 28 else 25
	local lbl = Instance.new("TextLabel")
	lbl.BackgroundTransparency = 1
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.Font = Enum.Font.FredokaOne
	lbl.Text = text
	lbl.TextColor3 = accentColor
	lbl.TextStrokeColor3 = GameConfig.Colors.DarkOutline
	lbl.TextStrokeTransparency = 0
	lbl.TextSize = if isPunchy then 38 else baseTextSize
	lbl.Parent = bb

	task.spawn(function()
		local elapsed = 0
		local duration = if isPunchy then 0.78 else 0.72
		local startPos = anchor.Position
		while elapsed < duration and anchor.Parent do
			local dt = RunService.RenderStepped:Wait()
			elapsed += dt
			local t = math.clamp(elapsed / duration, 0, 1)
			local rise = if isPunchy then (1 - (1 - t) * (1 - t)) * 4.8 else t * 4.2
			anchor.Position = startPos + Vector3.new(0, rise, 0)
			if isPunchy then
				if t < 0.22 then
					local popT = t / 0.22
					lbl.TextSize = math.floor(38 - (38 - baseTextSize) * (popT * popT) + math.sin(popT * math.pi) * 4 + 0.5)
				else
					lbl.TextSize = baseTextSize
				end
			end
			lbl.TextTransparency = if t > 0.55 then (t - 0.55) / 0.45 else 0
			lbl.TextStrokeTransparency = if t > 0.55 then (t - 0.55) / 0.45 else 0
		end
	end)
end

local function spawnFloatingPhpCue(worldPos: Vector3, amount: number, accentColor: Color3)
	spawnFloatingTextCue(worldPos, "+" .. formatPhp(amount), accentColor)
end

local function spawnYardFolkloreIncomePopups(lotId: number, playerPos: Vector3, trophyInstances: { any }?)
	local lotDef = GameConfig.getResidentialLot(lotId)
	if not lotDef then
		return
	end
	local dx = playerPos.X - lotDef.originPos.X
	local dz = playerPos.Z - lotDef.originPos.Z
	if (dx * dx + dz * dz) > (YARD_POPUP_MAX_DIST * YARD_POPUP_MAX_DIST) then
		return
	end

	local world = Workspace:FindFirstChild("BarangayWorld")
	local lotsRoot = if world then world:FindFirstChild("ResidentialLots") else nil
	local myLot = if lotsRoot then lotsRoot:FindFirstChild("Lot_" .. tostring(lotId)) else nil
	local penTrophies = if myLot then myLot:FindFirstChild("PenTrophies") else nil
	if not penTrophies then
		return
	end

	local candidates: { { pos: Vector3, phpPerSec: number } } = {}
	for _, entry in ipairs(penTrophies:GetChildren()) do
		local rateAttr = entry:GetAttribute("PhpPerSec")
		local model: Model? = if entry:IsA("Model") then entry else entry:FindFirstChildWhichIsA("Model")
		if typeof(rateAttr) ~= "number" and model then
			rateAttr = model:GetAttribute("PhpPerSec")
		end
		local phpPerSec = if typeof(rateAttr) == "number" then rateAttr else 0
		if phpPerSec <= 0 and trophyInstances then
			local uidAttr = entry:GetAttribute("TrophyUid") or (if model then model:GetAttribute("TrophyUid") else nil)
			if typeof(uidAttr) == "string" and uidAttr ~= "" then
				for _, inst in ipairs(trophyInstances) do
					if typeof(inst) == "table" and inst.uid == uidAttr and typeof(inst.phpPerSec) == "number" then
						phpPerSec = inst.phpPerSec
						break
					end
				end
			end
		end

		if phpPerSec > 0 then
			local popupPos: Vector3? = nil
			if model then
				local cf, size = model:GetBoundingBox()
				popupPos = cf.Position + Vector3.new(0, math.max(size.Y * 0.5, 1.2) + 0.35, 0)
			else
				local part = entry:FindFirstChildWhichIsA("BasePart", true)
				if part then
					popupPos = part.Position + Vector3.new(0, part.Size.Y * 0.5 + 0.5, 0)
				end
			end
			if popupPos then
				table.insert(candidates, { pos = popupPos, phpPerSec = phpPerSec })
			end
		end
	end

	local count = #candidates
	if count == 0 then
		return
	end

	local pickCount = math.min(count, math.random(1, 3))
	local brightGreen = Color3.fromRGB(74, 222, 128)
	local goldSparkleColors = {
		GameConfig.Colors.SunYellow,
		Color3.fromRGB(255, 224, 102),
		Color3.fromRGB(255, 245, 180),
	}
	for i = 1, pickCount do
		local swapIdx = math.random(i, count)
		candidates[i], candidates[swapIdx] = candidates[swapIdx], candidates[i]
		local picked = candidates[i]
		local jitter = Vector3.new((math.random() - 0.5) * 1.4, 0, (math.random() - 0.5) * 1.4)
		local popupOrigin = picked.pos + jitter
		local sparkleOrigin = popupOrigin - Vector3.new(0, 0.35, 0)
		local sparkleCount = math.random(4, 6)
		local label = "+" .. formatPhpPerSec(picked.phpPerSec)
		local delaySec = (i - 1) * 0.14
		if delaySec <= 0 then
			spawnFloatingTextCue(popupOrigin, label, brightGreen)
			spawnBurst(sparkleOrigin, sparkleCount, goldSparkleColors, 7.5, 0.28, 0.65)
		else
			task.delay(delaySec, function()
				spawnFloatingTextCue(popupOrigin, label, brightGreen)
				spawnBurst(sparkleOrigin, sparkleCount, goldSparkleColors, 7.5, 0.28, 0.65)
			end)
		end
	end
end

local function findRangeTargetAncestor(inst: Instance?): Instance?
	local cur: Instance? = inst
	while cur and cur ~= Workspace do
		if cur:GetAttribute("RangeTarget") == true
			or cur:GetAttribute("IsRangeTarget") == true
			or cur:GetAttribute("RangeTargetId") ~= nil
			or cur:GetAttribute("TargetId") ~= nil
			or (cur:GetAttribute("TrophyId") ~= nil and cur:GetAttribute("BiomeId") ~= nil)
		then
			return cur
		end
		if cur.Name == "RangeTarget" or string.sub(cur.Name, 1, 12) == "RangeTarget_" then
			return cur
		end
		local parent = cur.Parent
		if parent and (parent.Name == "RangeTargets" or parent.Name == "Targets") then
			local grandParent = parent.Parent
			if grandParent and grandParent.Name == "OpenFiestaRange" then
				return cur
			end
		end
		cur = parent
	end
	return nil
end

local function getRangeTargetPosition(target: Instance): Vector3?
	if target:IsA("BasePart") then
		return target.Position
	elseif target:IsA("Model") then
		if target.PrimaryPart then
			return target.PrimaryPart.Position
		end
		local cf, _ = target:GetBoundingBox()
		return cf.Position
	end
	return nil
end

-- ============================================================================
-- COMPACT NON-BLOCKING 3D ARROW/BEAM ONBOARDING TUTORIAL
-- ============================================================================
local onboardingState: {
	active: boolean,
	clock: number,
	folder: Folder?,
	playerAttachment: Attachment?,
	targetAnchor: Part?,
	targetAttachment: Attachment?,
	beam: Beam?,
	arrowModel: Model?,
	targetPos: Vector3,
} = {
	active = false,
	clock = 0,
	folder = nil,
	playerAttachment = nil,
	targetAnchor = nil,
	targetAttachment = nil,
	beam = nil,
	arrowModel = nil,
	targetPos = Vector3.zero,
}

local function getOnboardingFirstStationPos(): Vector3
	local pad = getWorldBoothPart("TumbangPreso", "EntryPad")
	if pad then
		return pad.Position + Vector3.new(0, 1.6, 0)
	end
	return GameConfig.Minigames.TumbangPreso.entryPadPos + Vector3.new(0, 1.6, 0)
end

local function clearOnboardingVisuals()
	if onboardingState.beam then
		onboardingState.beam:Destroy()
		onboardingState.beam = nil
	end
	if onboardingState.playerAttachment then
		onboardingState.playerAttachment:Destroy()
		onboardingState.playerAttachment = nil
	end
	if onboardingState.targetAnchor then
		onboardingState.targetAnchor:Destroy()
		onboardingState.targetAnchor = nil
	end
	onboardingState.targetAttachment = nil
	if onboardingState.arrowModel then
		onboardingState.arrowModel:Destroy()
		onboardingState.arrowModel = nil
	end
	if onboardingState.folder then
		onboardingState.folder:Destroy()
		onboardingState.folder = nil
	end
end

local function dismissOnboardingTutorial(player: Player?, hudController: any?)
	local wasActive = onboardingState.active
	onboardingState.active = false
	clearOnboardingVisuals()
	if player and player:GetAttribute("FiestaOnboardingDone") ~= true then
		player:SetAttribute("FiestaOnboardingDone", true)
	end
	if hudController and (wasActive or type(hudController.setOnboardingBanner) == "function") then
		if type(hudController.setOnboardingBanner) == "function" then
			hudController:setOnboardingBanner(false, nil, nil, false)
		end
	end
end

local function buildOnboardingArrowModel(parent: Instance): Model
	local model = Instance.new("Model")
	model.Name = "OnboardingGoldenArrow"

	local function makePart(name: string, size: Vector3, localCF: CFrame, color: Color3): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.Color = color
		p.Material = Enum.Material.Neon
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = false
		p.CFrame = localCF
		p.Parent = model
		return p
	end

	-- Local -Z points directly toward target in CFrame.lookAt(arrowPos, target)
	local shaft = makePart("ArrowShaft", Vector3.new(0.42, 0.24, 1.35), CFrame.new(0, 0, 0.25), GameConfig.Colors.SunYellow)
	makePart(
		"ArrowWingLeft",
		Vector3.new(0.36, 0.26, 1.15),
		CFrame.new(-0.34, 0, -0.52) * CFrame.Angles(0, math.rad(-38), 0),
		Color3.fromRGB(255, 224, 72)
	)
	makePart(
		"ArrowWingRight",
		Vector3.new(0.36, 0.26, 1.15),
		CFrame.new(0.34, 0, -0.52) * CFrame.Angles(0, math.rad(38), 0),
		Color3.fromRGB(255, 224, 72)
	)
	makePart("ArrowTip", Vector3.new(0.42, 0.28, 0.42), CFrame.new(0, 0, -0.94) * CFrame.Angles(0, math.rad(45), 0), GameConfig.Colors.White)

	model.PrimaryPart = shaft
	model.Parent = parent
	return model
end

local function startOnboardingTutorial(player: Player, hudController: any)
	if player:GetAttribute("FiestaOnboardingDone") == true then
		return
	end
	clearOnboardingVisuals()

	local folder = Instance.new("Folder")
	folder.Name = "FiestaOnboardingVFX"
	folder.Parent = Workspace
	onboardingState.folder = folder

	local targetPos = getOnboardingFirstStationPos()
	onboardingState.targetPos = targetPos

	local targetAnchor = Instance.new("Part")
	targetAnchor.Name = "OnboardingTargetAnchor"
	targetAnchor.Size = Vector3.new(0.4, 0.4, 0.4)
	targetAnchor.Transparency = 1
	targetAnchor.Anchored = true
	targetAnchor.CanCollide = false
	targetAnchor.CanTouch = false
	targetAnchor.CanQuery = false
	targetAnchor.CFrame = CFrame.new(targetPos)
	targetAnchor.Parent = folder
	onboardingState.targetAnchor = targetAnchor

	local targetAtt = Instance.new("Attachment")
	targetAtt.Name = "OnboardingBeamEnd"
	targetAtt.Parent = targetAnchor
	onboardingState.targetAttachment = targetAtt

	local char = player.Character
	local hrpInst = if char then char:FindFirstChild("HumanoidRootPart") else nil
	local playerAtt: Attachment? = nil
	if hrpInst and hrpInst:IsA("BasePart") then
		local att = Instance.new("Attachment")
		att.Name = "OnboardingBeamStart"
		att.Position = Vector3.new(0, 0.5, 0)
		att.Parent = hrpInst
		playerAtt = att
	end
	onboardingState.playerAttachment = playerAtt

	local beam = Instance.new("Beam")
	beam.Name = "OnboardingGoldenBeam"
	beam.Attachment0 = playerAtt
	beam.Attachment1 = targetAtt
	beam.Color = ColorSequence.new(GameConfig.Colors.SunYellow, Color3.fromRGB(255, 238, 140))
	beam.LightEmission = 1
	beam.LightInfluence = 0
	beam.Width0 = 0.65
	beam.Width1 = 1.05
	beam.FaceCamera = true
	beam.Segments = 14
	beam.CurveSize0 = 2.0
	beam.CurveSize1 = 2.0
	beam.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.18),
		NumberSequenceKeypoint.new(0.5, 0.06),
		NumberSequenceKeypoint.new(1, 0.25),
	})
	beam.Parent = folder
	onboardingState.beam = beam

	onboardingState.arrowModel = buildOnboardingArrowModel(folder)
	onboardingState.clock = 0
	onboardingState.active = true

	if hudController and type(hudController.setOnboardingBanner) == "function" then
		hudController:setOnboardingBanner(
			true,
			"QUICK TELEPORT & PLAY!",
			"Use top-right GAMES / PLAZA or follow the gold arrow!",
			true
		)
	end
end

local function updateOnboardingArrow(dt: number, hrp: BasePart?)
	if not onboardingState.active or not hrp or not hrp.Parent then
		return
	end
	onboardingState.clock += dt
	local targetPos = getOnboardingFirstStationPos()
	onboardingState.targetPos = targetPos
	if onboardingState.targetAnchor and onboardingState.targetAnchor.Parent then
		onboardingState.targetAnchor.CFrame = CFrame.new(targetPos)
	end

	-- Ensure beam start attachment stays bound to the active HumanoidRootPart
	local pAtt = onboardingState.playerAttachment
	if not pAtt or pAtt.Parent ~= hrp then
		if pAtt then
			pAtt:Destroy()
		end
		local newAtt = Instance.new("Attachment")
		newAtt.Name = "OnboardingBeamStart"
		newAtt.Position = Vector3.new(0, 0.5, 0)
		newAtt.Parent = hrp
		onboardingState.playerAttachment = newAtt
		if onboardingState.beam then
			onboardingState.beam.Attachment0 = newAtt
		end
	end

	local pulse = 0.5 + 0.5 * math.sin(onboardingState.clock * 5.0)
	if onboardingState.beam then
		onboardingState.beam.Width0 = 0.58 + pulse * 0.22
		onboardingState.beam.Width1 = 0.95 + pulse * 0.30
	end

	local arrow = onboardingState.arrowModel
	if arrow and arrow.Parent then
		local flatDelta = Vector3.new(targetPos.X - hrp.Position.X, 0, targetPos.Z - hrp.Position.Z)
		local dir = if flatDelta.Magnitude > 0.2 then flatDelta.Unit else hrp.CFrame.LookVector
		local bobY = math.sin(onboardingState.clock * 4.2) * 0.35
		local arrowPos = hrp.Position + dir * 4.5 + Vector3.new(0, 1.8 + bobY, 0)
		local lookTarget = Vector3.new(targetPos.X, arrowPos.Y, targetPos.Z)
		if (lookTarget - arrowPos).Magnitude < 0.2 then
			lookTarget = arrowPos + dir
		end
		arrow:PivotTo(CFrame.lookAt(arrowPos, lookTarget))
	end
end

-- Snappy 0.25s weapon-raise / aim-up Motor6D pose for the Fiesta Range firing deck
local function buildRangeAimUpPose(progress01: number, breathe: number): FullBodyPose
	local p = math.clamp(progress01, 0, 1)
	local ease = 1 - (1 - p) * (1 - p) * (1 - p)
	return {
		waist = Vector3.new(math.rad(-6 * ease), math.rad(-16 * ease), 0),
		neck = Vector3.new(math.rad(4 * ease), math.rad(16 * ease), 0),
		rightShoulder = Vector3.new(math.rad(88 * ease + breathe * 2.2), math.rad(12 * ease), math.rad(-8 * ease)),
		leftShoulder = Vector3.new(math.rad(76 * ease + breathe * 1.6), math.rad(-22 * ease), math.rad(14 * ease)),
		upperBodyOnly = true,
	}
end

-- Dramatic heavy recoil kick pose for Tirador / Fiesta Range shots:
-- torso snapped back, launcher arm kicked high upward, front knee braced!
local function buildRangeRecoilPose(progress01: number): FullBodyPose
	local p = math.clamp(progress01, 0, 1)
	local kick: number
	if p < 0.26 then
		local t = p / 0.26
		kick = math.sin(t * math.pi * 0.5)
	else
		local t = (p - 0.26) / 0.74
		kick = math.pow(1 - t, 1.55)
	end
	return {
		waist = Vector3.new(math.rad(-6 + 34 * kick), math.rad(-16 - 18 * kick), math.rad(-12 * kick)),
		neck = Vector3.new(math.rad(4 - 16 * kick), math.rad(16 + 14 * kick), 0),
		rightShoulder = Vector3.new(math.rad(88 + 66 * kick), math.rad(12 + 14 * kick), math.rad(-8 - 24 * kick)),
		leftShoulder = Vector3.new(math.rad(76 + 36 * kick), math.rad(-22 + 12 * kick), math.rad(14 + 22 * kick)),
		leftHip = Vector3.new(math.rad(48 * kick), 0, math.rad(6 * kick)),
		leftKnee = Vector3.new(math.rad(-64 * kick), 0, 0),
		rightHip = Vector3.new(math.rad(-22 * kick), 0, math.rad(-6 * kick)),
		rightKnee = Vector3.new(math.rad(-28 * kick), 0, 0),
	}
end

-- Glowing 3D launcher muzzle flash (neon starburst + expanding ring at the launcher tip)
local function spawnMuzzleFlash(origin: Vector3, aimDir: Vector3, accentColor: Color3)
	local parentContainer: Instance = activeVfxFolder or Workspace
	local dir = if aimDir.Magnitude > 0.001 then aimDir.Unit else Vector3.new(0, 0, -1)
	local basis = CFrame.lookAt(origin, origin + dir)

	local flashModel = Instance.new("Model")
	flashModel.Name = "LauncherMuzzleFlash"
	flashModel.Parent = parentContainer
	Debris:AddItem(flashModel, 0.24)

	local core = Instance.new("Part")
	core.Name = "MuzzleCore"
	core.Shape = Enum.PartType.Ball
	core.Size = Vector3.new(1.35, 1.35, 1.35)
	core.Color = GameConfig.Colors.White
	core.Material = Enum.Material.Neon
	core.Transparency = 0.05
	core.Anchored = true
	core.CanCollide = false
	core.CanTouch = false
	core.CanQuery = false
	core.CFrame = basis
	core.Parent = flashModel

	local rays: { Part } = {}
	local rayAngles = {
		CFrame.Angles(0, 0, 0),
		CFrame.Angles(0, 0, math.rad(45)),
		CFrame.Angles(0, 0, math.rad(90)),
		CFrame.Angles(0, 0, math.rad(135)),
	}
	for i, rot in ipairs(rayAngles) do
		local spike = Instance.new("Part")
		spike.Name = "MuzzleStarSpike_" .. tostring(i)
		spike.Size = Vector3.new(0.28, 2.8, 0.28)
		spike.Color = if i % 2 == 1 then accentColor else GameConfig.Colors.SunYellow
		spike.Material = Enum.Material.Neon
		spike.Transparency = 0.08
		spike.Anchored = true
		spike.CanCollide = false
		spike.CanTouch = false
		spike.CanQuery = false
		spike.CFrame = basis * rot
		spike.Parent = flashModel
		rays[i] = spike
	end

	spawnAirRing(origin + dir * 0.35, accentColor, 0.9, 5.2, 0.16)

	task.spawn(function()
		local elapsed = 0
		local duration = 0.14
		while elapsed < duration and flashModel.Parent do
			local dt = RunService.RenderStepped:Wait()
			elapsed += dt
			local t = math.clamp(elapsed / duration, 0, 1)
			local pop = 1 + math.sin(t * math.pi) * 0.65
			local coreScale = math.max(0.15, (1 - t * 0.7) * 1.45)
			core.Size = Vector3.new(coreScale, coreScale, coreScale)
			core.Transparency = 0.05 + t * 0.95
			for i, spike in ipairs(rays) do
				if spike.Parent then
					spike.Size = Vector3.new(0.28 * (1 - t * 0.6), 2.8 * pop, 0.28 * (1 - t * 0.6))
					spike.Transparency = 0.08 + t * 0.92
					spike.CFrame = basis * rayAngles[i] * CFrame.Angles(0, 0, t * 0.6)
				end
			end
		end
		if flashModel.Parent then
			flashModel:Destroy()
		end
	end)
end

local function attachHeldGearModel(char: Model?, gearId: string?)
	if not char or not char.Parent then
		return
	end
	local old = char:FindFirstChild("FiestaHeldGear")
	if old then
		old:Destroy()
	end
	if not gearId or gearId == "" then
		return
	end
	local hand = char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm")
	if not hand or not hand:IsA("BasePart") then
		return
	end

	local cfg = GameConfig :: any
	local model: Model
	if type(cfg.buildGearModel) == "function" then
		model = cfg.buildGearModel(gearId, 0.85)
	else
		model = Instance.new("Model")
		local grip = Instance.new("Part")
		grip.Name = "Root"
		grip.Size = Vector3.new(0.45, 1.4, 0.45)
		grip.Color = GameConfig.Colors.WarmWood
		grip.Material = Enum.Material.Wood
		grip.Parent = model
		model.PrimaryPart = grip
	end
	model.Name = "FiestaHeldGear"

	local root: BasePart? = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
	if not root then
		model:Destroy()
		return
	end
	model.PrimaryPart = root
	model:PivotTo(hand.CFrame * CFrame.new(0, -0.35, -0.85) * CFrame.Angles(math.rad(-12), 0, 0))

	for _, desc in ipairs(model:GetDescendants()) do
		if desc:IsA("BasePart") then
			desc.Anchored = false
			desc.CanCollide = false
			desc.CanTouch = false
			desc.CanQuery = false
			desc.Massless = true
			if desc ~= root then
				local w = Instance.new("WeldConstraint")
				w.Part0 = root
				w.Part1 = desc
				w.Parent = root
			end
		end
	end

	local handWeld = Instance.new("WeldConstraint")
	handWeld.Part0 = hand
	handWeld.Part1 = root
	handWeld.Parent = root
	model.Parent = char
end

local function spawnProjectileStreak(startPos: Vector3, endPos: Vector3, color: Color3, durationOverride: number?)
	local parentContainer: Instance = activeVfxFolder or Workspace
	local bolt = Instance.new("Part")
	bolt.Name = "RangeProjectileStreak"
	bolt.Shape = Enum.PartType.Ball
	bolt.Size = Vector3.new(1.35, 1.35, 1.35)
	bolt.Color = color
	bolt.Material = Enum.Material.Neon
	bolt.Anchored = true
	bolt.CanCollide = false
	bolt.CanTouch = false
	bolt.CanQuery = false
	bolt.CFrame = CFrame.new(startPos)
	bolt.Parent = parentContainer

	local att0 = Instance.new("Attachment")
	att0.Position = Vector3.new(0, 0.52, 0)
	att0.Parent = bolt
	local att1 = Instance.new("Attachment")
	att1.Position = Vector3.new(0, -0.52, 0)
	att1.Parent = bolt
	local trail = Instance.new("Trail")
	trail.Attachment0 = att0
	trail.Attachment1 = att1
	trail.Lifetime = 0.40
	trail.LightEmission = 1
	trail.WidthScale = NumberSequence.new(1.3, 0.05)
	trail.Color = ColorSequence.new(color, GameConfig.Colors.White)
	trail.Transparency = NumberSequence.new(0, 1)
	trail.Parent = bolt

	local att2 = Instance.new("Attachment")
	att2.Position = Vector3.new(0.48, 0, 0)
	att2.Parent = bolt
	local att3 = Instance.new("Attachment")
	att3.Position = Vector3.new(-0.48, 0, 0)
	att3.Parent = bolt
	local crossTrail = Instance.new("Trail")
	crossTrail.Attachment0 = att2
	crossTrail.Attachment1 = att3
	crossTrail.Lifetime = 0.30
	crossTrail.LightEmission = 1
	crossTrail.WidthScale = NumberSequence.new(0.85, 0.03)
	crossTrail.Color = ColorSequence.new(GameConfig.Colors.White, color)
	crossTrail.Transparency = NumberSequence.new(0.05, 1)
	crossTrail.Parent = bolt

	local wakeSparks = Instance.new("ParticleEmitter")
	wakeSparks.Rate = 20
	wakeSparks.Lifetime = NumberRange.new(0.12, 0.24)
	wakeSparks.Speed = NumberRange.new(2, 6)
	wakeSparks.SpreadAngle = Vector2.new(40, 40)
	wakeSparks.LightEmission = 1
	wakeSparks.Size = NumberSequence.new(0.30, 0)
	wakeSparks.Color = ColorSequence.new(GameConfig.Colors.White, color)
	wakeSparks.Transparency = NumberSequence.new(0.1, 1)
	wakeSparks.Parent = bolt

	local dist = (endPos - startPos).Magnitude
	local duration = durationOverride or math.clamp(dist / 260, 0.14, 0.34)
	local arcHeight = math.clamp(dist * 0.06, 1.4, 8.5)
	Debris:AddItem(bolt, duration + 0.45)

	task.spawn(function()
		local elapsed = 0
		while elapsed < duration and bolt.Parent do
			local dt = RunService.RenderStepped:Wait()
			elapsed += dt
			local t = math.clamp(elapsed / duration, 0, 1)
			local arcY = math.sin(t * math.pi) * arcHeight
			bolt.CFrame = CFrame.new(startPos:Lerp(endPos, t) + Vector3.new(0, arcY, 0))
				* CFrame.Angles(elapsed * 14, elapsed * 18, 0)
		end
		if bolt.Parent then
			wakeSparks.Enabled = false
			bolt.Transparency = 1
		end
	end)
end

local function spawnPalayokShatterBurst(origin: Vector3, potScale: number, accentColor: Color3, isGiantFinal: boolean)
	local parentContainer: Instance = activeVfxFolder or Workspace
	local clayPalette = {
		Color3.fromRGB(194, 96, 46),
		Color3.fromRGB(224, 134, 68),
		Color3.fromRGB(164, 76, 36),
	}
	local shardCount = if isGiantFinal then 14 else 12
	local shardScale = math.clamp(0.75 + potScale * 0.22, 0.85, 2.2)
	local shardSpeed = if isGiantFinal then 36 else 26

	-- 10-14 flying clay shards arcing outward with gravity
	for i = 1, shardCount do
		local shard = Instance.new("Part")
		shard.Name = "PalayokClayShard"
		shard.Size = Vector3.new(
			(0.65 + (i % 3) * 0.24) * shardScale,
			(0.24 + (i % 2) * 0.14) * shardScale,
			(0.55 + ((i + 1) % 3) * 0.22) * shardScale
		)
		shard.Color = clayPalette[((i - 1) % #clayPalette) + 1]
		shard.Material = Enum.Material.Sandstone
		shard.Anchored = false
		shard.CanCollide = false
		shard.CanTouch = false
		shard.CanQuery = false
		local angle = (i / shardCount) * math.pi * 2 + ((i % 3) - 1) * 0.18
		local spawnOffset = Vector3.new(math.cos(angle) * (0.6 * shardScale), (i % 3) * 0.35, math.sin(angle) * (0.6 * shardScale))
		shard.CFrame = CFrame.new(origin + spawnOffset) * CFrame.Angles(i * 0.7, angle, i * 0.4)
		local radial = shardSpeed * (0.72 + (i % 4) * 0.18)
		local upVel = shardSpeed * (0.75 + (i % 3) * 0.28)
		shard.AssemblyLinearVelocity = Vector3.new(math.cos(angle) * radial, upVel, math.sin(angle) * radial)
		shard.AssemblyAngularVelocity = Vector3.new(11 - (i % 5) * 3, 14, -9 + (i % 4) * 4)
		shard.Parent = parentContainer
		Debris:AddItem(shard, 1.45)
	end

	-- Colorful fiesta confetti pieces arcing outward with gravity
	local confettiPalette = {
		accentColor,
		GameConfig.Colors.SunYellow,
		GameConfig.Colors.FiestaRed,
		GameConfig.Colors.SkyBlue,
		GameConfig.Colors.LeafGreen,
		Color3.fromRGB(192, 132, 252),
		GameConfig.Colors.White,
	}
	local confettiCount = if isGiantFinal then 24 else 16
	local confScale = if isGiantFinal then 1.25 else 0.95
	local confSpeed = if isGiantFinal then 40 else 28
	for i = 1, confettiCount do
		local piece = Instance.new("Part")
		piece.Name = "PalayokFiestaConfetti"
		piece.Size = Vector3.new(0.62 * confScale, 0.10 * confScale, 0.36 * confScale)
		piece.Color = confettiPalette[((i - 1) % #confettiPalette) + 1]
		piece.Material = if i % 2 == 0 then Enum.Material.Neon else Enum.Material.SmoothPlastic
		piece.Anchored = false
		piece.CanCollide = false
		piece.CanTouch = false
		piece.CanQuery = false
		local angle = (i / confettiCount) * math.pi * 2 + 0.15
		piece.CFrame = CFrame.new(origin + Vector3.new(0, 0.4, 0)) * CFrame.Angles(i * 0.5, angle, i * 0.8)
		local radial = confSpeed * (0.55 + (i % 4) * 0.22)
		local upVel = confSpeed * (0.85 + (i % 5) * 0.20)
		piece.AssemblyLinearVelocity = Vector3.new(math.cos(angle) * radial, upVel, math.sin(angle) * radial)
		piece.AssemblyAngularVelocity = Vector3.new(16, 12, 18)
		piece.Parent = parentContainer
		Debris:AddItem(piece, 1.55)
	end

	-- Expanding shockwave air ring (double ring for Giant/Colossal!)
	spawnAirRing(origin, accentColor, if isGiantFinal then 4.8 else 2.6, if isGiantFinal then 30.0 else 17.5, 0.46)
	if isGiantFinal or potScale >= 3.0 then
		spawnAirRing(
			origin + Vector3.new(0, 0.5, 0),
			GameConfig.Colors.SunYellow,
			2.4,
			if isGiantFinal then 22.0 else 14.0,
			0.34
		)
	end
end

-- Drops a 3D Clay Palayok 14 studs above the impact spot with squash-and-stretch bounce,
-- rapid anticipation shakes & 7-tier escalation with 8 orbiting neon beams, hit-stop, and shatter-pop!
local function spawnImpactPalayokEscalation(
	impactPos: Vector3,
	finalSizeTier: string?,
	accentColor: Color3,
	onBeat: ((stepIdx: number, tierId: string, isShatter: boolean) -> ())?
)
	local parentContainer: Instance = activeVfxFolder or Workspace
	local baseGroundY = GameConfig.OpenRange.BaseY
	local baseBelly = Vector3.new(2.4, 2.1, 2.4)
	local baseRim = Vector3.new(0.45, 1.5, 1.5)
	local restCenterY = baseGroundY + baseBelly.Y * 0.5
	local dropHeight = 14
	local dropPos = Vector3.new(impactPos.X, restCenterY, impactPos.Z)

	local potModel = Instance.new("Model")
	potModel.Name = "ImpactEscalationPalayok"
	potModel.Parent = parentContainer
	Debris:AddItem(potModel, 6.2)

	local belly = Instance.new("Part")
	belly.Name = "ClayBelly"
	belly.Shape = Enum.PartType.Ball
	belly.Size = baseBelly
	belly.Color = Color3.fromRGB(194, 96, 46)
	belly.Material = Enum.Material.Sandstone
	belly.Anchored = true
	belly.CanCollide = false
	belly.CanTouch = false
	belly.CanQuery = false
	belly.CFrame = CFrame.new(dropPos.X, restCenterY + dropHeight, dropPos.Z)
	belly.Parent = potModel
	potModel.PrimaryPart = belly

	local rim = Instance.new("Part")
	rim.Name = "ClayRim"
	rim.Shape = Enum.PartType.Cylinder
	rim.Size = baseRim
	rim.Color = Color3.fromRGB(224, 134, 68)
	rim.Material = Enum.Material.Sandstone
	rim.Anchored = true
	rim.CanCollide = false
	rim.CanTouch = false
	rim.CanQuery = false
	rim.CFrame = CFrame.new(dropPos.X, restCenterY + dropHeight + baseBelly.Y * 0.52, dropPos.Z) * CFrame.Angles(0, 0, math.pi / 2)
	rim.Parent = potModel

	local rays: { Part } = {}
	for i = 1, 8 do
		local ray = Instance.new("Part")
		ray.Name = "LightRay_" .. tostring(i)
		ray.Size = Vector3.new(0.45, 9, 0.45)
		ray.Color = accentColor
		ray.Material = Enum.Material.Neon
		ray.Transparency = 1
		ray.Anchored = true
		ray.CanCollide = false
		ray.CanTouch = false
		ray.CanQuery = false
		ray.CFrame = CFrame.new(dropPos + Vector3.new(0, 4, 0))
		ray.Parent = potModel
		rays[i] = ray
	end

	local tierOrder = { "Normal", "Big", "Large", "Huge", "Massive", "Gigantic", "Colossal" }
	local fallbackScales = { 1.0, 1.35, 1.75, 2.3, 3.2, 4.35, 5.75 }
	local targetTierIdx = 1
	for i, tid in ipairs(tierOrder) do
		if tid == finalSizeTier then
			targetTierIdx = i
			break
		end
	end

	task.spawn(function()
		-- 1. Fast Quad.In drop from 14 studs above impact spot
		local dropElapsed = 0
		local dropDur = 0.20
		while dropElapsed < dropDur and belly.Parent do
			local dt = RunService.RenderStepped:Wait()
			dropElapsed += dt
			local t = math.clamp(dropElapsed / dropDur, 0, 1)
			local fallT = t * t
			local sxz = 1 - 0.08 * fallT
			local sy = 1 + 0.16 * fallT
			belly.Size = Vector3.new(baseBelly.X * sxz, baseBelly.Y * sy, baseBelly.Z * sxz)
			rim.Size = Vector3.new(baseRim.X * sy, baseRim.Y * sxz, baseRim.Z * sxz)
			local yNow = (baseGroundY + belly.Size.Y * 0.5) + (1 - fallT) * dropHeight
			belly.CFrame = CFrame.new(dropPos.X, yNow, dropPos.Z)
			rim.CFrame = CFrame.new(dropPos.X, yNow + belly.Size.Y * 0.52, dropPos.Z) * CFrame.Angles(0, 0, math.pi / 2)
		end

		-- 2. Impact Squash -> Rebound Stretch -> Elastic Settle
		if belly.Parent then
			spawnAirRing(
				Vector3.new(dropPos.X, baseGroundY + 0.25, dropPos.Z),
				Color3.fromRGB(235, 190, 128),
				1.6,
				6.2,
				0.26
			)
		end
		local bounceElapsed = 0
		local bounceDur = 0.26
		while bounceElapsed < bounceDur and belly.Parent do
			local dt = RunService.RenderStepped:Wait()
			bounceElapsed += dt
			local t = math.clamp(bounceElapsed / bounceDur, 0, 1)
			local sxz = 1
			local sy = 1
			local hopY = 0
			if t < 0.30 then
				local p = t / 0.30
				local sq = math.sin(p * math.pi * 0.5)
				sxz = 1 + 0.38 * sq
				sy = 1 - 0.42 * sq
			elseif t < 0.72 then
				local p = (t - 0.30) / 0.42
				local arc = math.sin(p * math.pi)
				sxz = 1.38 + (0.80 - 1.38) * math.min(1, p * 1.4) + (1 - 0.80) * math.max(0, (p - 0.5) * 2)
				sy = 0.58 + (1.30 - 0.58) * math.min(1, p * 1.4) + (1 - 1.30) * math.max(0, (p - 0.5) * 2)
				hopY = arc * 1.45
			else
				local p = (t - 0.72) / 0.28
				local damp = math.exp(-p * 5) * math.sin(p * math.pi * 2.2)
				sxz = 1 + 0.14 * damp
				sy = 1 - 0.14 * damp
			end
			belly.Size = Vector3.new(baseBelly.X * sxz, baseBelly.Y * sy, baseBelly.Z * sxz)
			rim.Size = Vector3.new(baseRim.X * sy, baseRim.Y * sxz, baseRim.Z * sxz)
			local yNow = baseGroundY + belly.Size.Y * 0.5 + hopY
			belly.CFrame = CFrame.new(dropPos.X, yNow, dropPos.Z)
			rim.CFrame = CFrame.new(dropPos.X, yNow + belly.Size.Y * 0.52, dropPos.Z) * CFrame.Angles(0, 0, math.pi / 2)
		end

		-- 3. Rapid Anticipation Micro-Shakes & 7-Tier Escalation with 8 Orbiting Neon Light Beams
		local prevScale = 1.0
		local orbitSpin = 0
		for stepIdx = 1, targetTierIdx do
			if not belly.Parent then
				break
			end
			local stepTierId = tierOrder[stepIdx]
			local stepTier = getSizeTierSafe(stepTierId)
			local cfgScale = if stepTier and stepTier.id == stepTierId then tonumber(stepTier.scale) else nil
			local targetScale = cfgScale or fallbackScales[stepIdx] or (1 + (stepIdx - 1) * 0.55)
			local stepColor: Color3 = if stepTier and stepTier.id == stepTierId and typeof(stepTier.color) == "Color3"
				then stepTier.color
				elseif stepTierId == "Gigantic" then Color3.fromRGB(249, 115, 22)
				elseif stepTierId == "Colossal" then Color3.fromRGB(255, 215, 64)
				else accentColor
			local isColossalStep = (stepTierId == "Colossal")
			local isGiganticPlus = (stepTierId == "Gigantic" or isColossalStep)

			-- Accelerating anticipation micro-shake before each pop
			local shakeDur = if isColossalStep then 0.17 elseif isGiganticPlus then 0.14 elseif stepIdx >= 5 then 0.12 else 0.09
			local shakeClock = 0
			while shakeClock < shakeDur and belly.Parent do
				local dt = RunService.RenderStepped:Wait()
				shakeClock += dt
				orbitSpin += dt * (4.5 + stepIdx * 0.9)
				local t = math.clamp(shakeClock / shakeDur, 0, 1)
				local freq = 34 + t * 48
				local jitterAmp = (0.10 + stepIdx * 0.055) * prevScale * t
				local jx = math.sin(shakeClock * freq) * jitterAmp
				local jz = math.cos(shakeClock * freq * 1.27) * jitterAmp
				local tiltZ = math.sin(shakeClock * freq) * math.rad(5 + stepIdx * 1.4) * t
				local compX = prevScale * (1 + 0.09 * t)
				local compY = prevScale * (1 - 0.11 * t)
				belly.Size = Vector3.new(baseBelly.X * compX, baseBelly.Y * compY, baseBelly.Z * compX)
				rim.Size = Vector3.new(baseRim.X * compY, baseRim.Y * compX, baseRim.Z * compX)
				local yCenter = baseGroundY + belly.Size.Y * 0.5
				belly.CFrame = CFrame.new(dropPos.X + jx, yCenter, dropPos.Z + jz) * CFrame.Angles(0, orbitSpin * 0.35, tiltZ)
				rim.CFrame = CFrame.new(dropPos.X + jx, yCenter + belly.Size.Y * 0.52, dropPos.Z + jz)
					* CFrame.Angles(0, 0, math.pi / 2 + tiltZ)
				for rIdx, ray in ipairs(rays) do
					if ray.Parent then
						local ang = (rIdx / #rays) * math.pi * 2 + orbitSpin
						local orbitR = (1.55 + stepIdx * 0.25) * prevScale * (1 - 0.2 * t)
						ray.Color = if isColossalStep then Color3.fromHSV(((orbitSpin * 0.3) + rIdx / #rays) % 1, 0.92, 1) else stepColor
						ray.Transparency = math.clamp(0.52 - stepIdx * 0.04, 0.18, 0.52)
						ray.Size = Vector3.new(0.40 * prevScale, 7.5 * prevScale, 0.40 * prevScale)
						ray.CFrame = CFrame.new(
							dropPos.X + math.cos(ang) * orbitR,
							yCenter + 2.0 * prevScale,
							dropPos.Z + math.sin(ang) * orbitR
						) * CFrame.Angles(0, -ang, math.rad(18 + stepIdx * 2.5))
					end
				end
			end

			-- Tier pop beat: FOV punch + micro screen-shake + expanding ring
			if onBeat then
				onBeat(stepIdx, stepTierId, false)
			end
			local stepDur = if isColossalStep then 0.40 elseif isGiganticPlus then 0.33 elseif stepIdx >= 5 then 0.28 else 0.23
			spawnAirRing(
				Vector3.new(dropPos.X, baseGroundY + 0.35, dropPos.Z),
				stepColor,
				2.0 * targetScale,
				(if isGiganticPlus then 11.0 else 8.8) * targetScale,
				stepDur
			)

			local stepClock = 0
			while stepClock < stepDur and belly.Parent do
				local dt = RunService.RenderStepped:Wait()
				stepClock += dt
				orbitSpin += dt * (5.2 + stepIdx * 1.15)
				local t = math.clamp(stepClock / stepDur, 0, 1)
				local easeOut = 1 - (1 - t) * (1 - t) * (1 - t)
				local baseLerp = prevScale + (targetScale - prevScale) * easeOut
				local overshoot = 1 + math.sin(t * math.pi) * (if isGiganticPlus then 0.22 else 0.17) * (1 - t * 0.35)
				local s = baseLerp * overshoot
				belly.Size = baseBelly * s
				rim.Size = baseRim * s
				local yCenter = baseGroundY + belly.Size.Y * 0.5
				belly.CFrame = CFrame.new(dropPos.X, yCenter, dropPos.Z) * CFrame.Angles(0, orbitSpin * 0.55, 0)
				rim.CFrame = CFrame.new(dropPos.X, yCenter + belly.Size.Y * 0.52, dropPos.Z) * CFrame.Angles(0, 0, math.pi / 2)
				if isColossalStep then
					local rainbowHue = (stepClock * 2.6) % 1
					belly.Color = Color3.fromRGB(194, 96, 46):Lerp(Color3.fromHSV(rainbowHue, 0.88, 1), 0.68)
				elseif stepIdx >= 3 then
					belly.Color = Color3.fromRGB(194, 96, 46):Lerp(stepColor, 0.50)
				end
				for rIdx, ray in ipairs(rays) do
					if ray.Parent then
						local ang = (rIdx / #rays) * math.pi * 2 + orbitSpin
						local orbitR = (1.65 + stepIdx * 0.30) * s
						local tilt = math.rad(20 + stepIdx * 3.2)
						if isColossalStep then
							ray.Color = Color3.fromHSV(((stepClock * 2.4) + (rIdx / #rays)) % 1, 0.94, 1)
						elseif rIdx % 2 == 0 then
							ray.Color = GameConfig.Colors.SunYellow
						else
							ray.Color = stepColor
						end
						ray.Transparency = if isGiganticPlus then 0.16 else 0.34
						ray.Size = Vector3.new(0.46 * s, (if isGiganticPlus then 12.0 else 9.2) * s, 0.46 * s)
						ray.CFrame = CFrame.new(
							dropPos.X + math.cos(ang) * orbitR,
							yCenter + 2.6 * s,
							dropPos.Z + math.sin(ang) * orbitR
						) * CFrame.Angles(0, -ang, tilt)
					end
				end
			end
			prevScale = targetScale
		end

		-- 4. Brief 0.06s Hit-Stop + Shatter-Pop Burst (10-14 clay shards + confetti + shockwave ring!)
		local finalPos = if belly.Parent then belly.Position else dropPos
		if onBeat then
			onBeat(targetTierIdx, tierOrder[targetTierIdx], true)
		end
		if belly.Parent then
			belly.Size = baseBelly * (prevScale * 1.12)
			task.wait(0.06)
		end
		local isGiantFinal = (finalSizeTier == "Gigantic" or finalSizeTier == "Colossal")
		spawnPalayokShatterBurst(finalPos, prevScale, accentColor, isGiantFinal)
		if potModel.Parent then
			potModel:Destroy()
		end
	end)
end

local activeGachaSpectacleToken = 0
local activeGachaSpectacleCleanup: (() -> ())? = nil

local function cleanupActiveGachaSpectacle()
	local fn = activeGachaSpectacleCleanup
	if fn then
		fn()
	end
end

local function spawnGachaShatterExplosion(origin: Vector3, accentColor: Color3, isHighRarity: boolean)
	local parentContainer: Instance = activeVfxFolder or Workspace
	local clayPalette = {
		Color3.fromRGB(196, 94, 46),
		Color3.fromRGB(228, 138, 72),
		Color3.fromRGB(166, 74, 34),
		Color3.fromRGB(214, 118, 58),
	}
	local shardSpeed = if isHighRarity then 36 else 29

	-- 18 flying 3D terracotta clay shards arcing outward with gravity
	for i = 1, 18 do
		local shard = Instance.new("Part")
		shard.Name = "GachaClayShard"
		shard.Size = Vector3.new(
			0.75 + (i % 3) * 0.28,
			0.26 + (i % 2) * 0.16,
			0.62 + ((i + 1) % 3) * 0.24
		)
		shard.Color = clayPalette[((i - 1) % #clayPalette) + 1]
		shard.Material = Enum.Material.Sandstone
		shard.Anchored = false
		shard.CanCollide = false
		shard.CanTouch = false
		shard.CanQuery = false
		local angle = (i / 18) * math.pi * 2 + ((i % 3) - 1) * 0.14
		local spawnOff = Vector3.new(math.cos(angle) * 0.9, ((i % 4) - 1) * 0.32, math.sin(angle) * 0.9)
		shard.CFrame = CFrame.new(origin + spawnOff) * CFrame.Angles(i * 0.65, angle, i * 0.45)
		local radial = shardSpeed * (0.68 + (i % 4) * 0.17)
		local upVel = shardSpeed * (0.72 + (i % 3) * 0.26)
		shard.AssemblyLinearVelocity = Vector3.new(math.cos(angle) * radial, upVel, math.sin(angle) * radial)
		shard.AssemblyAngularVelocity = Vector3.new(12 - (i % 5) * 3, 15, -10 + (i % 4) * 4)
		shard.Parent = parentContainer
		Debris:AddItem(shard, 1.8)
	end

	-- 28 fiesta confetti pieces bursting outward
	local confettiPalette = {
		accentColor,
		GameConfig.Colors.SunYellow,
		GameConfig.Colors.FiestaRed,
		GameConfig.Colors.SkyBlue,
		GameConfig.Colors.LeafGreen,
		Color3.fromRGB(192, 132, 252),
		GameConfig.Colors.White,
	}
	local confSpeed = if isHighRarity then 40 else 32
	for i = 1, 28 do
		local piece = Instance.new("Part")
		piece.Name = "GachaFiestaConfetti"
		piece.Size = Vector3.new(0.66, 0.10, 0.38)
		piece.Color = confettiPalette[((i - 1) % #confettiPalette) + 1]
		piece.Material = if i % 2 == 0 then Enum.Material.Neon else Enum.Material.SmoothPlastic
		piece.Anchored = false
		piece.CanCollide = false
		piece.CanTouch = false
		piece.CanQuery = false
		local angle = (i / 28) * math.pi * 2 + 0.12
		piece.CFrame = CFrame.new(origin + Vector3.new(0, 0.35, 0)) * CFrame.Angles(i * 0.5, angle, i * 0.8)
		local radial = confSpeed * (0.52 + (i % 4) * 0.21)
		local upVel = confSpeed * (0.80 + (i % 5) * 0.20)
		piece.AssemblyLinearVelocity = Vector3.new(math.cos(angle) * radial, upVel, math.sin(angle) * radial)
		piece.AssemblyAngularVelocity = Vector3.new(17, 13, 19)
		piece.Parent = parentContainer
		Debris:AddItem(piece, 1.9)
	end

	-- Expanding shockwave rings
	spawnAirRing(origin, accentColor, 2.6, if isHighRarity then 26 else 20, 0.48)
	spawnAirRing(origin + Vector3.new(0, 0.35, 0), GameConfig.Colors.SunYellow, 1.8, if isHighRarity then 18 else 14, 0.36)
end

type GachaShowcaseStage = {
	pedestalTopY: number,
	pedestalTopPos: Vector3,
	pedestalGlow: Part,
	spotlightCone: Part,
	stageLight: PointLight,
	potModel: Model,
	belly: Part,
	rim: Part,
	bands: { Part },
	cracks: { Part },
	rays: { Part },
}

local function buildGachaShowcaseStage(parent: Instance, basePos: Vector3, accentColor: Color3): GachaShowcaseStage
	local stoneBase = Instance.new("Part")
	stoneBase.Name = "ShowcaseStoneBase"
	stoneBase.Shape = Enum.PartType.Cylinder
	stoneBase.Size = Vector3.new(0.9, 8.2, 8.2)
	stoneBase.Color = Color3.fromRGB(214, 206, 192)
	stoneBase.Material = Enum.Material.Marble
	stoneBase.Anchored = true
	stoneBase.CanCollide = false
	stoneBase.CanTouch = false
	stoneBase.CanQuery = false
	stoneBase.CFrame = CFrame.new(basePos + Vector3.new(0, 0.45, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	stoneBase.Parent = parent

	local goldTier = Instance.new("Part")
	goldTier.Name = "ShowcaseGoldTrim"
	goldTier.Shape = Enum.PartType.Cylinder
	goldTier.Size = Vector3.new(0.65, 6.8, 6.8)
	goldTier.Color = Color3.fromRGB(244, 196, 62)
	goldTier.Material = Enum.Material.SmoothPlastic
	goldTier.Anchored = true
	goldTier.CanCollide = false
	goldTier.CanTouch = false
	goldTier.CanQuery = false
	goldTier.CFrame = CFrame.new(basePos + Vector3.new(0, 1.15, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	goldTier.Parent = parent

	local pedestalTopY = basePos.Y + 1.55
	local pedestalTopPos = Vector3.new(basePos.X, pedestalTopY, basePos.Z)

	local pedestalGlow = Instance.new("Part")
	pedestalGlow.Name = "ShowcaseTopGlow"
	pedestalGlow.Shape = Enum.PartType.Cylinder
	pedestalGlow.Size = Vector3.new(0.16, 5.8, 5.8)
	pedestalGlow.Color = GameConfig.Colors.SunYellow
	pedestalGlow.Material = Enum.Material.Neon
	pedestalGlow.Transparency = 0.25
	pedestalGlow.Anchored = true
	pedestalGlow.CanCollide = false
	pedestalGlow.CanTouch = false
	pedestalGlow.CanQuery = false
	pedestalGlow.CFrame = CFrame.new(basePos.X, pedestalTopY - 0.04, basePos.Z) * CFrame.Angles(0, 0, math.pi / 2)
	pedestalGlow.Parent = parent

	local stageLight = Instance.new("PointLight")
	stageLight.Color = Color3.fromRGB(255, 226, 150)
	stageLight.Brightness = 1.65
	stageLight.Range = 20
	stageLight.Parent = pedestalGlow

	local spotlightCone = Instance.new("Part")
	spotlightCone.Name = "ShowcaseSpotlightBeam"
	spotlightCone.Shape = Enum.PartType.Cylinder
	spotlightCone.Size = Vector3.new(18, 6.2, 6.2)
	spotlightCone.Color = Color3.fromRGB(255, 232, 165)
	spotlightCone.Material = Enum.Material.Neon
	spotlightCone.Transparency = 0.88
	spotlightCone.Anchored = true
	spotlightCone.CanCollide = false
	spotlightCone.CanTouch = false
	spotlightCone.CanQuery = false
	spotlightCone.CFrame = CFrame.new(basePos.X, pedestalTopY + 9, basePos.Z) * CFrame.Angles(0, 0, math.pi / 2)
	spotlightCone.Parent = parent

	local potModel = Instance.new("Model")
	potModel.Name = "GachaSpectaclePalayok"
	potModel.Parent = parent

	local startY = pedestalTopY + 1.55 + 16
	local belly = Instance.new("Part")
	belly.Name = "PalayokBelly"
	belly.Shape = Enum.PartType.Ball
	belly.Size = Vector3.new(3.6, 3.1, 3.6)
	belly.Color = Color3.fromRGB(196, 94, 46)
	belly.Material = Enum.Material.Sandstone
	belly.Anchored = true
	belly.CanCollide = false
	belly.CanTouch = false
	belly.CanQuery = false
	belly.CFrame = CFrame.new(basePos.X, startY, basePos.Z)
	belly.Parent = potModel
	potModel.PrimaryPart = belly

	local rim = Instance.new("Part")
	rim.Name = "PalayokRim"
	rim.Shape = Enum.PartType.Cylinder
	rim.Size = Vector3.new(0.62, 2.25, 2.25)
	rim.Color = Color3.fromRGB(228, 138, 72)
	rim.Material = Enum.Material.Sandstone
	rim.Anchored = true
	rim.CanCollide = false
	rim.CanTouch = false
	rim.CanQuery = false
	rim.CFrame = CFrame.new(basePos.X, startY + 1.55, basePos.Z) * CFrame.Angles(0, 0, math.pi / 2)
	rim.Parent = potModel

	local bandColors = { GameConfig.Colors.FiestaRed, GameConfig.Colors.SunYellow, GameConfig.Colors.SkyBlue }
	local bands: { Part } = {}
	for i = 1, 3 do
		local band = Instance.new("Part")
		band.Name = "PaintedBand_" .. tostring(i)
		band.Shape = Enum.PartType.Cylinder
		band.Size = Vector3.new(0.22, 3.55 - math.abs(i - 2) * 0.25, 3.55 - math.abs(i - 2) * 0.25)
		band.Color = bandColors[i]
		band.Material = Enum.Material.SmoothPlastic
		band.Anchored = true
		band.CanCollide = false
		band.CanTouch = false
		band.CanQuery = false
		band.CFrame = CFrame.new(basePos.X, startY + (i - 2) * 0.42, basePos.Z) * CFrame.Angles(0, 0, math.pi / 2)
		band.Parent = potModel
		bands[i] = band
	end

	local cracks: { Part } = {}
	for i = 1, 4 do
		local crack = Instance.new("Part")
		crack.Name = "GoldenCrackBand_" .. tostring(i)
		crack.Size = Vector3.new(0.16, 2.8, 3.74)
		crack.Color = GameConfig.Colors.SunYellow
		crack.Material = Enum.Material.Neon
		crack.Transparency = 1
		crack.Anchored = true
		crack.CanCollide = false
		crack.CanTouch = false
		crack.CanQuery = false
		crack.CFrame = CFrame.new(basePos.X, startY, basePos.Z) * CFrame.Angles(0, (i - 1) * (math.pi / 4), math.rad(14 * (if i % 2 == 0 then 1 else -1)))
		crack.Parent = potModel
		cracks[i] = crack
	end

	local rays: { Part } = {}
	for i = 1, 8 do
		local ray = Instance.new("Part")
		ray.Name = "GachaLightBeam_" .. tostring(i)
		ray.Size = Vector3.new(0.42, 10.5, 0.42)
		ray.Color = accentColor
		ray.Material = Enum.Material.Neon
		ray.Transparency = 1
		ray.Anchored = true
		ray.CanCollide = false
		ray.CanTouch = false
		ray.CanQuery = false
		ray.CFrame = CFrame.new(pedestalTopPos + Vector3.new(0, 4, 0))
		ray.Parent = parent
		rays[i] = ray
	end

	return {
		pedestalTopY = pedestalTopY,
		pedestalTopPos = pedestalTopPos,
		pedestalGlow = pedestalGlow,
		spotlightCone = spotlightCone,
		stageLight = stageLight,
		potModel = potModel,
		belly = belly,
		rim = rim,
		bands = bands,
		cracks = cracks,
		rays = rays,
	}
end

local function playGachaPalayokSpectacle(
	localPlayer: Player,
	hud: FiestaHUD.FiestaHUDController,
	payload: FiestaHUD.GachaRevealPayload
)
	cleanupActiveGachaSpectacle()
	activeGachaSpectacleToken += 1
	local myToken = activeGachaSpectacleToken

	local char = localPlayer.Character
	local hrpInst = if char then char:FindFirstChild("HumanoidRootPart") else nil
	local hrp: BasePart? = if hrpInst and hrpInst:IsA("BasePart") then hrpInst else nil
	local hum: Humanoid? = if char then char:FindFirstChildOfClass("Humanoid") else nil

	local floorY = GameConfig.Plaza.FloorTopY
	local forward = Vector3.new(0, 0, -1)
	local basePos = Vector3.new(
		GameConfig.ZoneGeometry.GachaStation.StationPos.X,
		floorY,
		GameConfig.ZoneGeometry.GachaStation.StationPos.Z
	)
	if hrp then
		local flatLook = Vector3.new(hrp.CFrame.LookVector.X, 0, hrp.CFrame.LookVector.Z)
		if flatLook.Magnitude > 0.05 then
			forward = flatLook.Unit
		end
		basePos = Vector3.new(hrp.Position.X + forward.X * 10, floorY, hrp.Position.Z + forward.Z * 10)
	end

	local raritiesMap = GameConfig.Rarities :: { [string]: { color: Color3 } }
	local rarityOrder = GameConfig.RarityOrder :: { string }
	local targetRarityIdx = 1
	for idx, rId in ipairs(rarityOrder) do
		if rId == payload.rarity then
			targetRarityIdx = idx
			break
		end
	end
	local finalRarityDef = raritiesMap[payload.rarity]
	local finalColor = if finalRarityDef then finalRarityDef.color else GameConfig.Colors.SunYellow
	local isCelestial = (payload.rarity == "Celestial")

	local vfxRoot = Instance.new("Folder")
	vfxRoot.Name = "GachaPalayokSpectacleVFX"
	vfxRoot.Parent = activeVfxFolder or Workspace

	local cleanedUp = false
	local function cleanupSpectacle()
		if cleanedUp then
			return
		end
		cleanedUp = true
		if activeGachaSpectacleToken == myToken then
			activeGachaSpectacleToken += 1
		end
		if activeGachaSpectacleCleanup == cleanupSpectacle then
			activeGachaSpectacleCleanup = nil
		end
		if vfxRoot.Parent then
			vfxRoot:Destroy()
		end
		local cam = Workspace.CurrentCamera
		if cam then
			cam.CameraType = Enum.CameraType.Custom
			cam.FieldOfView = DEFAULT_FOV
			local curChar = localPlayer.Character
			local curHum = if curChar then curChar:FindFirstChildOfClass("Humanoid") else hum
			if curHum and curHum.Parent then
				cam.CameraSubject = curHum
			end
		end
	end
	activeGachaSpectacleCleanup = cleanupSpectacle

	local stage = buildGachaShowcaseStage(vfxRoot, basePos, finalColor)
	local baseBelly = Vector3.new(3.6, 3.1, 3.6)
	local baseRim = Vector3.new(0.62, 2.25, 2.25)
	local focusPos = stage.pedestalTopPos + Vector3.new(0, 2.6, 0)
	local desiredCamPos = stage.pedestalTopPos - forward * 11.5 + Vector3.new(0, 4.6, 0)
	local baseCamCF = computeSafeCameraCFrame(focusPos, desiredCamPos, char)

	local camera = Workspace.CurrentCamera
	if camera then
		camera.CameraType = Enum.CameraType.Scriptable
		camera.FieldOfView = DEFAULT_FOV
		camera.CFrame = baseCamCF
	end

	local function posePot(centerPos: Vector3, sxz: number, sy: number, rollRad: number, yawRad: number)
		stage.belly.Size = Vector3.new(baseBelly.X * sxz, baseBelly.Y * sy, baseBelly.Z * sxz)
		stage.rim.Size = Vector3.new(baseRim.X * sy, baseRim.Y * sxz, baseRim.Z * sxz)
		local potCF = CFrame.new(centerPos) * CFrame.Angles(0, yawRad, rollRad)
		stage.belly.CFrame = potCF
		stage.rim.CFrame = potCF * CFrame.new(0, stage.belly.Size.Y * 0.50, 0) * CFrame.Angles(0, 0, math.pi / 2)
		for bIdx, band in ipairs(stage.bands) do
			if band.Parent then
				local bWidth = (3.55 - math.abs(bIdx - 2) * 0.25) * sxz
				band.Size = Vector3.new(0.22 * sy, bWidth, bWidth)
				band.CFrame = potCF * CFrame.new(0, (bIdx - 2) * 0.42 * sy, 0) * CFrame.Angles(0, 0, math.pi / 2)
			end
		end
		for cIdx, crack in ipairs(stage.cracks) do
			if crack.Parent then
				crack.Size = Vector3.new(0.16 * sxz, 2.85 * sy, 3.76 * sxz)
				crack.CFrame = potCF * CFrame.Angles(0, (cIdx - 1) * (math.pi / 4), math.rad(14 * (if cIdx % 2 == 0 then 1 else -1)))
			end
		end
	end

	-- Launch paired HUD rarity escalation banner + reveal card (onContinue cleans up 3D VFX + camera)
	local hudAny = hud :: any
	if type(hudAny.playGachaSpectacleUI) == "function" then
		hudAny:playGachaSpectacleUI(payload, cleanupSpectacle)
	else
		hud:playGachaReveal(payload)
		task.delay(6.5, function()
			if activeGachaSpectacleToken == myToken then
				cleanupSpectacle()
			end
		end)
	end

	task.spawn(function()
		-- BEAT 1: Drop & Slam (0.35s total: 0.21s Quad.In drop from 16 studs + 0.14s squash-and-stretch bounce)
		local dropDur = 0.21
		local dropElapsed = 0
		while dropElapsed < dropDur and activeGachaSpectacleToken == myToken and stage.belly.Parent do
			local dt = RunService.RenderStepped:Wait()
			dropElapsed += dt
			local t = math.clamp(dropElapsed / dropDur, 0, 1)
			local fallT = t * t
			local sxz = 1 - 0.10 * fallT
			local sy = 1 + 0.18 * fallT
			local yCenter = (stage.pedestalTopY + (baseBelly.Y * sy) * 0.5) + (1 - fallT) * 16
			posePot(Vector3.new(basePos.X, yCenter, basePos.Z), sxz, sy, 0, t * 0.4)
			if camera then
				camera.CFrame = baseCamCF
				camera.FieldOfView = DEFAULT_FOV
			end
		end
		if activeGachaSpectacleToken ~= myToken then
			return
		end

		-- Impact dust air ring + squash-and-stretch bounce (0.14s)
		spawnAirRing(stage.pedestalTopPos + Vector3.new(0, 0.15, 0), Color3.fromRGB(238, 202, 146), 2.2, 10.5, 0.34)
		local bounceDur = 0.14
		local bounceElapsed = 0
		while bounceElapsed < bounceDur and activeGachaSpectacleToken == myToken and stage.belly.Parent do
			local dt = RunService.RenderStepped:Wait()
			bounceElapsed += dt
			local t = math.clamp(bounceElapsed / bounceDur, 0, 1)
			local sxz: number
			local sy: number
			local hopY = 0
			if t < 0.42 then
				local p = t / 0.42
				local sq = math.sin(p * math.pi * 0.5)
				sxz = 1 + 0.36 * sq
				sy = 1 - 0.38 * sq
			else
				local p = (t - 0.42) / 0.58
				sxz = 1.36 - 0.36 * p - math.sin(p * math.pi) * 0.14
				sy = 0.62 + 0.38 * p + math.sin(p * math.pi) * 0.18
				hopY = math.sin(p * math.pi) * 0.95
			end
			local yCenter = stage.pedestalTopY + (baseBelly.Y * sy) * 0.5 + hopY
			posePot(Vector3.new(basePos.X, yCenter, basePos.Z), sxz, sy, 0, 0.4)
			if camera then
				local shake = (1 - t) * 0.35
				camera.CFrame = baseCamCF * CFrame.new(math.sin(t * 75) * shake, math.cos(t * 90) * shake * 0.6, 0)
			end
		end
		if activeGachaSpectacleToken ~= myToken then
			return
		end

		-- BEAT 2: Anticipation Wobble & Rarity Escalation (1.1s)
		local wobbleDur = 1.1
		local wobbleElapsed = 0
		local orbitSpin = 0
		local lastStepIdx = 0
		while wobbleElapsed < wobbleDur and activeGachaSpectacleToken == myToken and stage.belly.Parent do
			local dt = RunService.RenderStepped:Wait()
			wobbleElapsed += dt
			local t = math.clamp(wobbleElapsed / wobbleDur, 0, 1)
			local easeInOut = t * t * (3 - 2 * t)
			orbitSpin += dt * (3.5 + t * 8.5)

			local stepIdx = math.clamp(math.floor(t * targetRarityIdx) + 1, 1, targetRarityIdx)
			local stepRarityId = rarityOrder[stepIdx] or "Common"
			local stepDef = raritiesMap[stepRarityId]
			local stepColor = if stepDef then stepDef.color else GameConfig.Colors.SunYellow
			if stepIdx > lastStepIdx then
				lastStepIdx = stepIdx
				if stepIdx > 1 then
					spawnAirRing(stage.pedestalTopPos + Vector3.new(0, 0.25, 0), stepColor, 2.0, 9.5 + stepIdx * 1.1, 0.28)
				end
			end

			local freq = 14 + t * 34
			local rockRad = math.sin(wobbleElapsed * freq) * math.rad(8 + t * 20)
			local pulse = 1 + math.abs(math.sin(wobbleElapsed * freq * 0.5)) * (0.04 + t * 0.08)
			local sxz = pulse * (1 + t * 0.06)
			local sy = (2 - pulse) * (1 + t * 0.04)
			local yCenter = stage.pedestalTopY + (baseBelly.Y * sy) * 0.5
			posePot(Vector3.new(basePos.X, yCenter, basePos.Z), sxz, sy, rockRad, 0.4 + math.sin(wobbleElapsed * 8) * 0.15)

			-- Glowing golden crack bands intensifying into escalating rarity color
			local crackColor = GameConfig.Colors.SunYellow:Lerp(stepColor, math.clamp(t * 1.15, 0, 1))
			local crackTrans = math.clamp(0.92 - t * 0.88, 0.04, 0.92)
			for _, crack in ipairs(stage.cracks) do
				if crack.Parent then
					crack.Color = crackColor
					crack.Transparency = crackTrans
				end
			end
			stage.pedestalGlow.Color = crackColor
			stage.spotlightCone.Color = stepColor
			stage.stageLight.Color = stepColor

			-- 8 orbiting rarity light beams
			for rIdx, ray in ipairs(stage.rays) do
				if ray.Parent then
					local ang = (rIdx / 8) * math.pi * 2 + orbitSpin
					local orbitR = 2.6 + t * 1.2
					local tilt = math.rad(16 + t * 16)
					if stepRarityId == "Celestial" then
						ray.Color = Color3.fromHSV(((wobbleElapsed * 2.2) + (rIdx / 8)) % 1, 0.92, 1)
					elseif rIdx % 2 == 0 then
						ray.Color = GameConfig.Colors.SunYellow
					else
						ray.Color = stepColor
					end
					ray.Transparency = math.clamp(0.75 - t * 0.58, 0.15, 0.75)
					ray.Size = Vector3.new(0.36 + t * 0.20, 7.5 + t * 5.5, 0.36 + t * 0.20)
					ray.CFrame = CFrame.new(
						basePos.X + math.cos(ang) * orbitR,
						yCenter + 2.4 + t * 1.2,
						basePos.Z + math.sin(ang) * orbitR
					) * CFrame.Angles(0, -ang, tilt)
				end
			end

			-- Camera FOV tightening (70 -> 54) + subtle escalating tremble
			if camera then
				camera.FieldOfView = DEFAULT_FOV - 16 * easeInOut
				local shakeAmp = t * t * 0.24
				camera.CFrame = baseCamCF * CFrame.new(
					math.sin(wobbleElapsed * 68) * shakeAmp,
					math.cos(wobbleElapsed * 82) * shakeAmp * 0.7,
					0
				)
			end
		end
		if activeGachaSpectacleToken ~= myToken then
			return
		end

		-- BEAT 3A: Crisp 0.07s Hit-Stop + Micro Camera Shake
		local potCenter = if stage.belly.Parent then stage.belly.Position else (stage.pedestalTopPos + Vector3.new(0, 1.8, 0))
		posePot(potCenter, 1.16, 1.12, 0, 0.4)
		for _, crack in ipairs(stage.cracks) do
			if crack.Parent then
				crack.Color = GameConfig.Colors.White
				crack.Transparency = 0
			end
		end
		local hitStopElapsed = 0
		while hitStopElapsed < 0.07 and activeGachaSpectacleToken == myToken do
			local dt = RunService.RenderStepped:Wait()
			hitStopElapsed += dt
			if camera then
				camera.FieldOfView = 54
				camera.CFrame = baseCamCF * CFrame.new(
					math.sin(hitStopElapsed * 190) * 0.38,
					math.cos(hitStopElapsed * 210) * 0.28,
					0
				)
			end
		end
		if activeGachaSpectacleToken ~= myToken then
			return
		end

		-- BEAT 3B: Shatter Explosion (18 clay shards + 28 fiesta confetti + expanding shockwave ring)
		if stage.potModel.Parent then
			stage.potModel:Destroy()
		end
		spawnGachaShatterExplosion(potCenter, finalColor, targetRarityIdx >= 5)
		stage.pedestalGlow.Color = finalColor
		stage.spotlightCone.Color = finalColor
		stage.spotlightCone.Transparency = 0.80
		stage.stageLight.Color = finalColor
		stage.stageLight.Brightness = 2.4

		-- Unveiling the spinning, glowing 3D Folklore/Hero model rising smoothly above the pedestal
		local heroOk, builtHero = pcall(GameConfig.buildTrophyModel, payload.trophyId, payload.variantId, 1.35)
		local heroModel: Model? = if heroOk and typeof(builtHero) == "Instance" and builtHero:IsA("Model") then builtHero else nil
		local heroHalfY = 1.6
		if heroModel then
			heroModel.Name = "GachaRevealedHero"
			for _, desc in ipairs(heroModel:GetDescendants()) do
				if desc:IsA("BasePart") then
					desc.Anchored = true
					desc.CanCollide = false
					desc.CanTouch = false
					desc.CanQuery = false
				end
			end
			heroModel.Parent = vfxRoot
			local _, bboxSize = heroModel:GetBoundingBox()
			heroHalfY = math.max(1.0, bboxSize.Y * 0.5)
			local heroHighlight = Instance.new("Highlight")
			heroHighlight.FillColor = finalColor
			heroHighlight.FillTransparency = 0.84
			heroHighlight.OutlineColor = finalColor
			heroHighlight.OutlineTransparency = 0.08
			heroHighlight.Parent = heroModel
			if heroModel.PrimaryPart then
				local heroLight = Instance.new("PointLight")
				heroLight.Color = finalColor
				heroLight.Brightness = 2.0
				heroLight.Range = 16
				heroLight.Parent = heroModel.PrimaryPart
			end
		end

		local riseDur = 0.60
		local holdElapsed = 0
		local startHeroY = stage.pedestalTopY + heroHalfY + 0.2
		local targetHeroY = stage.pedestalTopY + heroHalfY + 2.4
		while activeGachaSpectacleToken == myToken and vfxRoot.Parent do
			local dt = RunService.RenderStepped:Wait()
			holdElapsed += dt
			orbitSpin += dt * 1.9

			local riseT = math.clamp(holdElapsed / riseDur, 0, 1)
			local easeOut = 1 - (1 - riseT) * (1 - riseT) * (1 - riseT)
			local overshoot = if riseT < 1 then math.sin(riseT * math.pi) * 0.45 else 0
			local bobY = if riseT >= 1 then math.sin((holdElapsed - riseDur) * 2.5) * 0.28 else 0
			local curY = startHeroY + (targetHeroY - startHeroY) * easeOut + overshoot + bobY

			if heroModel and heroModel.Parent then
				heroModel:PivotTo(CFrame.new(basePos.X, curY, basePos.Z) * CFrame.Angles(0, holdElapsed * 1.45, 0))
			end

			for rIdx, ray in ipairs(stage.rays) do
				if ray.Parent then
					local ang = (rIdx / 8) * math.pi * 2 + orbitSpin
					local orbitR = 3.2 + easeOut * 1.2
					local tilt = math.rad(28 + easeOut * 10)
					if isCelestial then
						ray.Color = Color3.fromHSV(((holdElapsed * 1.4) + (rIdx / 8)) % 1, 0.90, 1)
					elseif rIdx % 2 == 0 then
						ray.Color = GameConfig.Colors.SunYellow
					else
						ray.Color = finalColor
					end
					ray.Transparency = 0.26 + math.sin(holdElapsed * 3.5 + rIdx) * 0.10
					ray.Size = Vector3.new(0.42, 11.5, 0.42)
					ray.CFrame = CFrame.new(
						basePos.X + math.cos(ang) * orbitR,
						curY + 1.8,
						basePos.Z + math.sin(ang) * orbitR
					) * CFrame.Angles(0, -ang, tilt)
				end
			end

			if camera then
				local camFov = 54 + 8 * easeOut + math.sin(riseT * math.pi) * 4
				camera.FieldOfView = camFov
				local shakeFade = math.max(0, 1 - holdElapsed / 0.28)
				local shakeOff = if shakeFade > 0
					then CFrame.new(math.sin(holdElapsed * 95) * 0.32 * shakeFade, math.cos(holdElapsed * 110) * 0.24 * shakeFade, 0)
					else CFrame.identity
				camera.CFrame = baseCamCF * shakeOff
			end
		end
	end)
end

local FiestaController = {}
local started = false

function FiestaController.start()
	local localPlayer = Players.LocalPlayer
	if not localPlayer then
		return
	end
	if started or localPlayer:GetAttribute("FiestaControllerInitialized") then
		return
	end
	started = true
	localPlayer:SetAttribute("FiestaControllerInitialized", true)

	local remotes = (function()
		local folder = ReplicatedStorage:WaitForChild("Remotes")
		return {
			AwardBarya = folder:WaitForChild("AwardBarya") :: RemoteEvent,
			BuyItem = folder:WaitForChild("BuyItem") :: RemoteFunction,
			SyncData = folder:WaitForChild("SyncData") :: RemoteEvent,
			TrainPower = folder:WaitForChild("TrainPower") :: RemoteEvent,
			OpenPalayok = folder:WaitForChild("OpenPalayok") :: RemoteEvent,
			EquipTrophy = folder:WaitForChild("EquipTrophy") :: RemoteEvent,
			PlaceTrophy = folder:WaitForChild("PlaceTrophy") :: RemoteEvent,
			MythicAnnouncement = folder:WaitForChild("MythicAnnouncement") :: RemoteEvent,
			UpgradeBahay = folder:WaitForChild("UpgradeBahay") :: RemoteEvent,
			CollectLotIncome = waitRemoteEvent(folder, "CollectLotIncome"),
			PlaceLotTrophy = folder:WaitForChild("PlaceLotTrophy") :: RemoteEvent,
			EquipBestTrophies = folder:WaitForChild("EquipBestTrophies") :: RemoteEvent,
			RangeHit = folder:WaitForChild("RangeHit") :: RemoteEvent,
			UnlockGame = folder:WaitForChild("UnlockGame") :: RemoteEvent,
			-- Shoot-an-Animal / Fiesta Range Overhaul Remotes
			BuyGear = waitRemoteEvent(folder, "BuyGear"),
			EquipGear = waitRemoteEvent(folder, "EquipGear"),
			UpgradeDummy = waitRemoteEvent(folder, "UpgradeDummy"),
			UpgradePenSlots = waitRemoteEvent(folder, "UpgradePenSlots"),
			SellTrophy = waitRemoteEvent(folder, "SellTrophy"),
			PickUpTrophy = waitRemoteEvent(folder, "PickUpTrophy"),
			EquipTrail = waitRemoteEvent(folder, "EquipTrail"),
			-- [TEMP QA TEST HELPER - REMOVE BEFORE RELEASE]
			AddInfiniteMoney = folder:WaitForChild("AddInfiniteMoney") :: RemoteEvent,
		}
	end)()

local playerGui = localPlayer:WaitForChild("PlayerGui")
for _, oldName in ipairs({ "BarangayFiestaHUD", "ApexLaunchHUD" }) do
	local old = playerGui:FindFirstChild(oldName)
	if old then
		old:Destroy()
	end
end
local hud = FiestaHUD.new(playerGui)

-- Synced player economy & cosmetics state
local unlockedGames: { [string]: boolean } = {
	TumbangPreso = true,
}
local gameStats: { [string]: any } = {}
local displayedTrophies: { any }? = nil
local shopState: FiestaHUD.ShopState = {
	barya = GameConfig.StarterBarya,
	throwPower = 0,
	owned = {},
	equipped = {},
	trophies = {},
	equippedTrophy = nil,
	lotId = nil,
	houseStage = 1,
	lotStoredPhp = 0,
	lotPhpPerMin = 0,
}

local simState = {
	unlockedGames = unlockedGames,
	gameStats = gameStats,
	lotPhpPerSec = 0,
	ownedGear = { KawayanTirador = true } :: { [string]: boolean },
	equippedGearId = "KawayanTirador",
	dummyStage = 1,
	penSlotTier = 1,
	maxPenSlots = 4,
	unlockedTrails = {} :: { [string]: boolean },
	equippedTrailId = nil :: string?,
	trophyInstances = {} :: { any },
	discoveredTrophies = {} :: { [string]: boolean },
	unlockAlerts = {} :: { any },
	hotbarSlot = 0,
	nearbyDummyUpgrade = false,
	nearbyPenSlots = false,
	yardPopupTimer = 0,
	shopPadRequireExit = false,
	shopReopenCooldownUntil = 0,
	wasShopOpen = false,
	rangeLockToastUntil = 0,
}

local function isGameUnlocked(gameId: string): boolean
	if gameId == "TumbangPreso" then
		return true
	end
	return simState.unlockedGames[gameId] == true
end

local function markShopClosed()
	simState.shopPadRequireExit = true
	simState.shopReopenCooldownUntil = os.clock() + 2.5
end

local function getPointerGuiPos(inputPos: Vector3?): Vector2
	if inputPos then
		return Vector2.new(inputPos.X, inputPos.Y)
	end
	local m = UserInputService:GetMouseLocation()
	local inset = GuiService:GetGuiInset()
	return Vector2.new(m.X - inset.X, m.Y - inset.Y)
end

local function isPointerOverHud(pos: Vector2): boolean
	local guiObjects = playerGui:GetGuiObjectsAtPosition(pos.X, pos.Y)
	for _, obj in ipairs(guiObjects) do
		if obj.Visible and not isScopeDecoration(obj, playerGui) then
			if obj:IsA("GuiButton") then
				return true
			end
			if obj.Name ~= "FiestaRangeOverlay" and obj.Active and obj.BackgroundTransparency < 0.92 then
				return true
			end
			if obj.Name ~= "FiestaRangeOverlay"
				and obj:IsA("Frame")
				and obj.BackgroundTransparency < 0.85
				and obj.AbsoluteSize.X < 900
				and obj.AbsoluteSize.Y < 700
			then
				return true
			end
		end
	end
	return false
end

local function pushHudState()
	local stateAny = shopState :: any
	stateAny.unlockedGames = unlockedGames
	stateAny.gameStats = gameStats
	stateAny.displayedTrophies = displayedTrophies
	stateAny.lotPhpPerSec = simState.lotPhpPerSec
	stateAny.ownedGear = simState.ownedGear
	stateAny.equippedGearId = simState.equippedGearId
	stateAny.dummyStage = simState.dummyStage
	stateAny.penSlotTier = simState.penSlotTier
	stateAny.maxPenSlots = simState.maxPenSlots
	stateAny.unlockedTrails = simState.unlockedTrails
	stateAny.equippedTrailId = simState.equippedTrailId
	stateAny.trophyInstances = simState.trophyInstances
	stateAny.discoveredTrophies = simState.discoveredTrophies
	stateAny.unlockAlerts = simState.unlockAlerts
	hud:updateShopState(shopState)
	local hudAny = hud :: any
	if type(hudAny.updateProgressionState) == "function" then
		hudAny:updateProgressionState(unlockedGames, gameStats)
	end
end

pushHudState()

-- Hub, training & active minigame state
local activeGame: MinigameId? = nil
local nearbyGame: MinigameId? = nil
local nearbyGacha = false
local nearbyPedestalIndex: number? = nil
local nearbyLotUpgrade = false
local nearbyLotPedestalSlot: number? = nil
local pedestalCursor = 0
local wasCarryingTrophy = false
local padLockUntil = 0
local isExiting = false
local sessionToken = 0
local exitCooldownUntil: { [MinigameId]: number } = {}
local trainState = {
	inTraining = false,
	cooldownUntil = 0,
	autoTimer = 0,
	bonusTimer = 0,
	bonusVisible = false,
	bonusHideAt = 0,
	throwAnim = 0,
	workoutClock = 0,
	repCounter = 0,
	activeLotId = nil :: number?,
	standPos = GameConfig.ZoneGeometry.TrainingCorner.StandPos,
	targetPos = GameConfig.ZoneGeometry.TrainingCorner.TargetPos,
	exitCF = nil :: CFrame?,
}

-- Simultaneous Multi-Player Open Fiesta Range state
local rangeState = {
	inOpenRange = false,
	camActive = false,
	aimUpStart = 0,
	leaveCooldownUntil = 0,
	hatchRevealActive = false,
	zoomDist = 24,
	zoomTarget = 24,
	zoomAlpha = 0.63,
	lastHudZoomAlpha = -1,
	pinchStartZoom = 24,
	fireHeld = false,
	lastThrowAt = 0,
	throwPoseStart = 0,
	throwPoseUntil = 0,
	hitStopUntil = 0,
	maxBarPart = nil :: Part?,
	maxBarEdgeAnchor = nil :: Part?,
	maxBarLabel = nil :: TextLabel?,
	aimRingPart = nil :: Part?,
	maxArcParts = {} :: { Part },
	lastBarCenterX = math.huge,
	lastHudDist = -1,
	lastHudZone = "",
	lastImpactPos = Vector3.new(0, GameConfig.OpenRange.BaseY + 3, GameConfig.OpenRange.FiringLineZ - 30),
	aimYaw = 0,
	aimPitch = -0.09,
	aimYawTarget = 0,
	aimPitchTarget = -0.09,
	usingTouchAim = false,
	camSequenceMode = "none" :: "none" | "bulletTime" | "palayokFocus",
	camSequenceToken = 0,
	camSeqStart = 0,
	camSeqDuration = 0.35,
	camSeqStartPos = Vector3.zero,
	camSeqEndPos = Vector3.zero,
	camSeqArcHeight = 4,
	camSeqSizeTier = "Normal",
	camSeqFocusStart = 0,
	camSeqFocusUntil = 0,
	palayokFovPunch = 0,
	palayokShakeAmp = 0,
	palayokShakePhase = 0,
}
local lastEquipBestVisible: boolean? = nil

-- Saved movement & third-person camera state
local savedMovementState: SavedMovementState? = nil
local fovPopOffset = 0
local hiddenBoothBillboards: { BillboardGui } = {}

local function restoreHiddenBoothBillboards()
	for _, bb in ipairs(hiddenBoothBillboards) do
		if bb.Parent then
			bb.Enabled = true
		end
	end
	table.clear(hiddenBoothBillboards)
end

local function hideActiveBoothBillboards(boothId: MinigameId)
	restoreHiddenBoothBillboards()
	local world = Workspace:FindFirstChild("BarangayWorld")
	if not world then
		return
	end
	local boothFolder = world:FindFirstChild(boothId)
	if boothFolder then
		for _, desc in ipairs(boothFolder:GetDescendants()) do
			if desc:IsA("BillboardGui") and desc.Enabled then
				desc.Enabled = false
				table.insert(hiddenBoothBillboards, desc)
			end
		end
	end
	-- Also hide the hero "Walk here to play!" billboard while playing Tumbang Preso
	if boothId == "TumbangPreso" then
		local plaza = world:FindFirstChild("Plaza")
		local pulseRing = if plaza then plaza:FindFirstChild("HeroPulseRing") else nil
		if pulseRing then
			for _, desc in ipairs(pulseRing:GetDescendants()) do
				if desc:IsA("BillboardGui") and desc.Enabled then
					desc.Enabled = false
					table.insert(hiddenBoothBillboards, desc)
				end
			end
		end
	end
end

-- Temporary client VFX folder for flying tsinelas, confetti, shards, sticks
local vfxFolder = Instance.new("Folder")
vfxFolder.Name = "FiestaClientVFX"
vfxFolder.Parent = Workspace
activeVfxFolder = vfxFolder

-- Persistent client folder for Open Fiesta Range personal MAX RANGE bar
local rangeVisualsFolder = Instance.new("Folder")
rangeVisualsFolder.Name = "FiestaRangeVisuals"
rangeVisualsFolder.Parent = Workspace

-- Per-minigame runtime state
local paloState = {
	height = 0,
	vel = 0,
	wins = 0,
	celebrating = false,
	celebrateStart = 0,
	lastSlideVfxAt = 0,
	orbitActive = false,
	handToggle = false,
	climbSway = 0,
	climbPhase = 0,
	climbTargetPhase = 0,
	summitFreezeUntil = 0,
}

local tumbangState = {
	stage = "Aim" :: "Aim" | "Power" | "Windup" | "Flying" | "Resetting",
	clock = 0,
	windupT = 0,
	releaseClock = 0,
	aim01 = 0.5,
	manualAim = false,
	power01 = 0.5,
	streak = 0,
	activeThrowLine = GameConfig.ThrowLines[1] :: GameConfig.ThrowLineDef,
	arrow = nil :: Part?,
	slipper = nil :: Part?,
	flightT = 0,
	startPos = Vector3.zero,
	endPos = Vector3.zero,
	canTumbling = false,
	canVel = Vector3.zero,
	canPos = Vector3.zero,
	canRot = Vector3.zero,
}

local luksongState = {
	round = 1,
	x = GameConfig.ZoneGeometry.LuksongTinik.LaneStartX,
	y = 0,
	vy = 0,
	jumped = false,
	takeoffSquashUntil = 0,
	pendingVy = 0,
	windTrailPart = nil :: Part?,
	clearedThisRun = false,
	paused = false,
	clipped = false,
	knockVx = 0,
	spin = 0,
	sprintClock = 0,
	landedAt = 0,
	landedUntil = 0,
	meterPhase = 0,
	meterAlpha = 0,
}

local palayokState = {
	clock = 0,
	streak = 0,
	angle = 0,
	prevAngle = 0,
	aimAngle = 0,
	cooldown = 0,
	swingAnim = 0,
	smearSpawned = false,
	hitStopUntil = 0,
	stick = nil :: Part?,
	batViewmodel = nil :: Model?,
	batReachMult = 1.0,
	fpHiddenChar = nil :: Model?,
	fpActive = false,
}

local function triggerFovPop(deltaFov: number)
	fovPopOffset = math.clamp(fovPopOffset + deltaFov, -8, 12)
end

local function restoreDefaultCamera(hum: Humanoid?, hrpOverride: BasePart?)
	fovPopOffset = 0
	rangeState.palayokFovPunch = 0
	rangeState.palayokShakeAmp = 0
	if hum then
		hum.CameraOffset = Vector3.zero
	end
	local camera = Workspace.CurrentCamera
	if camera then
		camera.CameraType = Enum.CameraType.Custom
		if hum then
			camera.CameraSubject = hum
		end
		camera.FieldOfView = DEFAULT_FOV
		local hrp: BasePart? = hrpOverride
		local char: Model? = nil
		if hum and hum.Parent and hum.Parent:IsA("Model") then
			char = hum.Parent
			if not hrp then
				local found = char:FindFirstChild("HumanoidRootPart")
				if found and found:IsA("BasePart") then
					hrp = found
				end
			end
		end
		if hrp then
			local focusPos = hrp.Position + Vector3.new(0, 2.2, 0)
			local desiredPos = hrp.Position - hrp.CFrame.LookVector * 13.5 + Vector3.new(0, 5.5, 0)
			camera.CFrame = computeSafeCameraCFrame(focusPos, desiredPos, char)
		end
	end
end

local function ensureThirdPersonCamera(camera: Camera?, hum: Humanoid, desiredOffset: Vector3, dt: number)
	hum.CameraOffset = hum.CameraOffset:Lerp(desiredOffset, math.clamp(dt * 8, 0, 1))
	if not camera then
		return
	end
	if camera.CameraType ~= Enum.CameraType.Custom then
		camera.CameraType = Enum.CameraType.Custom
	end
	if camera.CameraSubject ~= hum then
		camera.CameraSubject = hum
	end

	fovPopOffset += (0 - fovPopOffset) * math.clamp(dt * 7, 0, 1)
	if math.abs(fovPopOffset) < 0.05 then
		fovPopOffset = 0
	end
	local targetFov = DEFAULT_FOV + fovPopOffset
	camera.FieldOfView += (targetFov - camera.FieldOfView) * math.clamp(dt * 10, 0, 1)

	-- Raycast collision guard against BarangayWorld so pillars, poles, or spectators never obstruct the camera
	local char = if hum.Parent and hum.Parent:IsA("Model") then hum.Parent else nil
	local hrpInst = if char then char:FindFirstChild("HumanoidRootPart") else nil
	if hrpInst and hrpInst:IsA("BasePart") then
		local focusPos = hrpInst.Position + Vector3.new(0, 2.4, 0)
		local camPos = camera.CFrame.Position
		local toCam = camPos - focusPos
		if toCam.Magnitude > 1.5 then
			local safeCF = computeSafeCameraCFrame(focusPos, camPos, char)
			if (safeCF.Position - camPos).Magnitude > 0.35 then
				camera.CFrame = camera.CFrame:Lerp(safeCF, math.clamp(dt * 18, 0, 1))
			end
		end
	end
end

local function getCharParts(): (Model?, Humanoid?, BasePart?)
	local char = localPlayer.Character
	if not char then
		return nil, nil, nil
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if hum and hrp and hrp:IsA("BasePart") then
		return char, hum, hrp
	end
	return char, hum, nil
end

local function clearClientVFX()
	vfxFolder:ClearAllChildren()
	tumbangState.arrow = nil
	tumbangState.slipper = nil
	palayokState.stick = nil
	palayokState.batViewmodel = nil
end

local function resetTinCanTransform()
	local can = getWorldBoothPart("TumbangPreso", "TinCan")
	if can then
		local geo = GameConfig.ZoneGeometry.TumbangPreso
		can.CFrame = CFrame.new(geo.CanBasePos + Vector3.new(0, geo.CanHeight * 0.5 + 0.3, 0))
			* CFrame.Angles(0, 0, math.pi / 2)
	end
	tumbangState.canTumbling = false
end

local function updateLuksongBarHeight()
	local geo = GameConfig.ZoneGeometry.LuksongTinik
	local h = geo.BaseBarHeight + (luksongState.round - 1) * geo.BarRisePerRound
	local bar = getWorldBoothPart("LuksongTinik", "JumpBar")
	if bar then
		bar.CFrame = CFrame.new(geo.BarX, GameConfig.Plaza.FloorTopY + h, geo.LaneZ)
		bar.Color = GameConfig.Colors.LeafGreen
	end

	-- Visibly stack glowing 3D "Tinik" hurdle segments up to the current round height
	local visibleSegments = math.clamp(luksongState.round + 1, 2, 6)
	local segSpacing = h / visibleSegments
	for i = 1, 6 do
		local seg = getWorldBoothPart("LuksongTinik", "TinikSegment_" .. tostring(i))
		if seg then
			if i <= visibleSegments then
				seg.Transparency = 0.05
				seg.CFrame = CFrame.new(geo.BarX, GameConfig.Plaza.FloorTopY + (i - 0.5) * segSpacing, geo.LaneZ)
				seg.Color = if i % 2 == 1 then GameConfig.Colors.Bamboo else GameConfig.Colors.SunYellow
			else
				seg.Transparency = 1
			end
		end
	end
end

-- ============================================================================
-- PROCEDURAL FULL-BODY CHARACTER ANIMATOR (R15 + R6, RunService.Stepped)
-- ============================================================================
local poseState = {
	cachedRig = nil :: RigJoints?,
	current = makeZeroResolvedPose(),
	target = makeZeroResolvedPose(),
	active = false,
	upperBodyOnly = false,
	blendWeight = 0,
	lerpSpeed = 18,
}

local function resolveRigJoints(char: Model?): RigJoints?
	if not char or not char.Parent then
		poseState.cachedRig = nil
		return nil
	end
	local cached = poseState.cachedRig
	if cached and cached.character == char then
		if (cached.waist and cached.waist.Parent) or (cached.rightShoulder and cached.rightShoulder.Parent) then
			return cached
		end
	end

	local hum = char:FindFirstChildOfClass("Humanoid")
	local isR15 = if hum then (hum.RigType == Enum.HumanoidRigType.R15) else true
	local rig: RigJoints = {
		character = char,
		isR15 = isR15,
		waist = nil,
		neck = nil,
		rightShoulder = nil,
		leftShoulder = nil,
		rightHip = nil,
		leftHip = nil,
		rightKnee = nil,
		leftKnee = nil,
	}

	for _, desc in ipairs(char:GetDescendants()) do
		if desc:IsA("Motor6D") then
			local n = desc.Name
			if n == "Waist" then
				rig.waist = desc
				rig.isR15 = true
			elseif n == "RootJoint" then
				if not rig.waist then
					rig.waist = desc
				end
				if not hum then
					rig.isR15 = false
				end
			elseif n == "Neck" then
				rig.neck = desc
			elseif n == "RightShoulder" or n == "Right Shoulder" then
				rig.rightShoulder = desc
			elseif n == "LeftShoulder" or n == "Left Shoulder" then
				rig.leftShoulder = desc
			elseif n == "RightHip" or n == "Right Hip" then
				rig.rightHip = desc
			elseif n == "LeftHip" or n == "Left Hip" then
				rig.leftHip = desc
			elseif n == "RightKnee" then
				rig.rightKnee = desc
			elseif n == "LeftKnee" then
				rig.leftKnee = desc
			end
		end
	end

	poseState.cachedRig = rig
	return rig
end

local function setFullBodyPose(pose: FullBodyPose, lerpSpeed: number?)
	poseState.target.waist = pose.waist or Vector3.zero
	poseState.target.neck = pose.neck or Vector3.zero
	poseState.target.rightShoulder = pose.rightShoulder or Vector3.zero
	poseState.target.leftShoulder = pose.leftShoulder or Vector3.zero
	poseState.target.rightHip = pose.rightHip or Vector3.zero
	poseState.target.leftHip = pose.leftHip or Vector3.zero
	poseState.target.rightKnee = pose.rightKnee or Vector3.zero
	poseState.target.leftKnee = pose.leftKnee or Vector3.zero
	poseState.upperBodyOnly = pose.upperBodyOnly == true
	poseState.lerpSpeed = lerpSpeed or 18
	poseState.active = true
end

local function resetCharacterPose(char: Model?, immediate: boolean?)
	poseState.active = false
	poseState.target = makeZeroResolvedPose()
	if immediate then
		poseState.upperBodyOnly = false
		poseState.blendWeight = 0
		poseState.current = makeZeroResolvedPose()
		local rig = resolveRigJoints(char or localPlayer.Character)
		resetRigTransforms(rig)
	end
end

local function applyCarryArmPose(_char: Model?)
	setFullBodyPose({
		rightShoulder = Vector3.new(math.rad(76), 0, math.rad(12)),
		leftShoulder = Vector3.new(math.rad(76), 0, math.rad(-12)),
		upperBodyOnly = true,
	}, 14)
end

local function stepFullBodyAnimator(dt: number)
	local char = localPlayer.Character
	local rig = resolveRigJoints(char)
	if not rig then
		poseState.blendWeight = 0
		return
	end

	if poseState.active then
		poseState.blendWeight = math.min(1, poseState.blendWeight + dt * 16)
		local alpha = math.clamp(dt * poseState.lerpSpeed, 0, 1)
		poseState.current.waist = poseState.current.waist:Lerp(poseState.target.waist, alpha)
		poseState.current.neck = poseState.current.neck:Lerp(poseState.target.neck, alpha)
		poseState.current.rightShoulder = poseState.current.rightShoulder:Lerp(poseState.target.rightShoulder, alpha)
		poseState.current.leftShoulder = poseState.current.leftShoulder:Lerp(poseState.target.leftShoulder, alpha)
		poseState.current.rightHip = poseState.current.rightHip:Lerp(poseState.target.rightHip, alpha)
		poseState.current.leftHip = poseState.current.leftHip:Lerp(poseState.target.leftHip, alpha)
		poseState.current.rightKnee = poseState.current.rightKnee:Lerp(poseState.target.rightKnee, alpha)
		poseState.current.leftKnee = poseState.current.leftKnee:Lerp(poseState.target.leftKnee, alpha)
	elseif poseState.blendWeight > 0 then
		poseState.blendWeight = math.max(0, poseState.blendWeight - dt * 7.5)
		local alpha = math.clamp(dt * 14, 0, 1)
		poseState.current.waist = poseState.current.waist:Lerp(Vector3.zero, alpha)
		poseState.current.neck = poseState.current.neck:Lerp(Vector3.zero, alpha)
		poseState.current.rightShoulder = poseState.current.rightShoulder:Lerp(Vector3.zero, alpha)
		poseState.current.leftShoulder = poseState.current.leftShoulder:Lerp(Vector3.zero, alpha)
		poseState.current.rightHip = poseState.current.rightHip:Lerp(Vector3.zero, alpha)
		poseState.current.leftHip = poseState.current.leftHip:Lerp(Vector3.zero, alpha)
		poseState.current.rightKnee = poseState.current.rightKnee:Lerp(Vector3.zero, alpha)
		poseState.current.leftKnee = poseState.current.leftKnee:Lerp(Vector3.zero, alpha)
		if poseState.blendWeight <= 0.001 then
			poseState.blendWeight = 0
			poseState.upperBodyOnly = false
			resetRigTransforms(rig)
			return
		end
	else
		return
	end

	local w = poseState.blendWeight
	local isR15 = rig.isR15
	if rig.rightShoulder and rig.rightShoulder.Parent then
		rig.rightShoulder.Transform = CFrame.identity:Lerp(
			buildJointTransform(isR15, "rightShoulder", poseState.current.rightShoulder),
			w
		)
	end
	if rig.leftShoulder and rig.leftShoulder.Parent then
		rig.leftShoulder.Transform = CFrame.identity:Lerp(
			buildJointTransform(isR15, "leftShoulder", poseState.current.leftShoulder),
			w
		)
	end

	if not poseState.upperBodyOnly then
		if rig.waist and rig.waist.Parent then
			rig.waist.Transform = CFrame.identity:Lerp(buildJointTransform(isR15, "waist", poseState.current.waist), w)
		end
		if rig.neck and rig.neck.Parent then
			rig.neck.Transform = CFrame.identity:Lerp(buildJointTransform(isR15, "neck", poseState.current.neck), w)
		end
		if rig.rightHip and rig.rightHip.Parent then
			rig.rightHip.Transform = CFrame.identity:Lerp(
				buildJointTransform(isR15, "rightHip", poseState.current.rightHip),
				w
			)
		end
		if rig.leftHip and rig.leftHip.Parent then
			rig.leftHip.Transform = CFrame.identity:Lerp(
				buildJointTransform(isR15, "leftHip", poseState.current.leftHip),
				w
			)
		end
		if rig.rightKnee and rig.rightKnee.Parent then
			rig.rightKnee.Transform = CFrame.identity:Lerp(
				buildJointTransform(isR15, "rightKnee", poseState.current.rightKnee),
				w
			)
		end
		if rig.leftKnee and rig.leftKnee.Parent then
			rig.leftKnee.Transform = CFrame.identity:Lerp(
				buildJointTransform(isR15, "leftKnee", poseState.current.leftKnee),
				w
			)
		end
	end
end

local function updateThrowLineVisuals()
	local power = shopState.throwPower or 0
	for _, lineDef in ipairs(GameConfig.ThrowLines) do
		local part = getWorldBoothPart("TumbangPreso", "ThrowLine_" .. tostring(lineDef.id))
		if part then
			local unlocked = power >= lineDef.requiredPower
			part.Color = if unlocked then lineDef.color else Color3.fromRGB(142, 138, 130)
			part.Material = if unlocked then Enum.Material.Neon else Enum.Material.SmoothPlastic
			part.Transparency = if unlocked then 0 else 0.45
		end
	end
end

local function awardPlayerBarya(
	minigameId: MinigameId,
	amount: number,
	toastPrefix: string?,
	streakCount: number?,
	worldCuePos: Vector3?
)
	local rarity = if streakCount and streakCount >= 1 then GameConfig.rollBonusRarity(streakCount) else nil
	local finalAmount = if rarity then math.floor(amount * rarity.multiplier + 0.5) else amount

	remotes.AwardBarya:FireServer(minigameId, finalAmount)
	local displayAmount = if shopState.owned["GoldenTsinelas"] then math.floor(finalAmount * 1.15 + 0.5) else finalAmount

	-- One clean currency-counter pulse + optional rising "+Php X" world cue (~0.7s)
	local hudAny = hud :: any
	if type(hudAny.pulseCashPill) == "function" then
		hudAny:pulseCashPill(displayAmount)
	else
		hud:pulsePhpCounter()
	end
	local cueColor = if rarity then rarity.color else GameConfig.Colors.SunYellow
	if worldCuePos then
		spawnFloatingPhpCue(worldCuePos, displayAmount, cueColor)
	end

	if rarity then
		local rarityText = string.format("%s  +%s!", rarity.announcement, formatPhp(displayAmount))
		hud:showToast(rarityText, rarity.color)
	else
		local text = if toastPrefix
			then string.format("%s  +%s!", toastPrefix, formatPhp(displayAmount))
			else string.format("+%s!", formatPhp(displayAmount))
		hud:showToast(text, GameConfig.Colors.SunYellow)
	end
end

-- ============================================================================
-- ENTER / EXIT MINIGAMES
-- ============================================================================
local function exitMinigame()
	if isExiting or not activeGame then
		return
	end
	isExiting = true

	local exitingId = activeGame
	local now = os.clock()
	sessionToken += 1 -- Invalidates ALL pending task.delay timers & auto-restart callbacks
	activeGame = nil
	nearbyGame = nil
	padLockUntil = now + 2.5
	exitCooldownUntil[exitingId] = now + 2.5
	fovPopOffset = 0

	-- Reset all per-minigame state flags cleanly
	paloState.height = 0
	paloState.vel = 0
	paloState.wins = 0
	paloState.celebrating = false
	paloState.celebrateStart = 0
	paloState.lastSlideVfxAt = 0
	paloState.orbitActive = false
	paloState.climbPhase = 0
	paloState.climbTargetPhase = 0

	tumbangState.stage = "Aim"
	tumbangState.clock = 0
	tumbangState.windupT = 0
	tumbangState.releaseClock = 0
	tumbangState.aim01 = 0.5
	tumbangState.manualAim = false
	tumbangState.power01 = 0.5
	tumbangState.streak = 0
	tumbangState.flightT = 0
	tumbangState.canTumbling = false

	luksongState.round = 1
	luksongState.x = GameConfig.ZoneGeometry.LuksongTinik.LaneStartX
	luksongState.y = 0
	luksongState.vy = 0
	luksongState.jumped = false
	luksongState.takeoffSquashUntil = 0
	luksongState.pendingVy = 0
	if luksongState.windTrailPart and luksongState.windTrailPart.Parent then
		luksongState.windTrailPart:Destroy()
	end
	luksongState.windTrailPart = nil
	luksongState.clearedThisRun = false
	luksongState.paused = false
	luksongState.clipped = false
	luksongState.knockVx = 0
	luksongState.spin = 0
	luksongState.sprintClock = 0
	luksongState.landedAt = 0
	luksongState.landedUntil = 0
	luksongState.meterPhase = 0
	luksongState.meterAlpha = 0
	ContextActionService:UnbindAction(LUKSONG_CAS_ACTION)

	palayokState.clock = 0
	palayokState.streak = 0
	palayokState.angle = 0
	palayokState.prevAngle = 0
	palayokState.aimAngle = 0
	palayokState.cooldown = 0
	palayokState.swingAnim = 0
	palayokState.smearSpawned = false
	if palayokState.batViewmodel and palayokState.batViewmodel.Parent then
		palayokState.batViewmodel:Destroy()
	end
	palayokState.batViewmodel = nil
	if palayokState.fpHiddenChar then
		setLocalFirstPersonHidden(palayokState.fpHiddenChar, false)
		palayokState.fpHiddenChar = nil
	end
	palayokState.fpActive = false

	clearClientVFX()
	restoreHiddenBoothBillboards()
	resetTinCanTransform()
	updateLuksongBarHeight()
	updatePalayokVisual(0, true)

	local char, hum, hrp = getCharParts()
	setLocalFirstPersonHidden(char, false)
	resetCharacterPose(char, true)
	local saved = savedMovementState
	savedMovementState = nil

	if hum then
		hum.PlatformStand = false
		if saved then
			hum.UseJumpPower = saved.useJumpPower
			hum.WalkSpeed = saved.walkSpeed
			hum.JumpPower = saved.jumpPower
			hum.JumpHeight = saved.jumpHeight
			hum.AutoRotate = saved.autoRotate
		else
			hum.WalkSpeed = if shopState.equipped["TurboBoots"] then 24 else 16
			hum.JumpPower = 50
			hum.JumpHeight = 7.2
			hum.AutoRotate = true
		end
		hum.CameraOffset = Vector3.zero
	end

	if hrp then
		hrp.Anchored = false
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero

		-- Teleport cleanly well outside the EntryPad radius toward center court facing inward
		local def = GameConfig.Minigames[exitingId]
		local courtCenter = GameConfig.Environment.CourtCenter
		local toCenter = (courtCenter - def.entryPadPos)
		local flatDir = Vector3.new(toCenter.X, 0, toCenter.Z)
		local exitPos = def.entryPadPos + (if flatDir.Magnitude > 0.1 then flatDir.Unit * 22 else Vector3.zero)
		local safePos = Vector3.new(exitPos.X, GameConfig.Plaza.FloorTopY + 3.5, exitPos.Z)
		hrp.CFrame = CFrame.lookAt(safePos, Vector3.new(courtCenter.X, safePos.Y, courtCenter.Z))
	end

	restoreDefaultCamera(hum, hrp)

	hud:clearToast()
	hud:setPlazaPrompt(nil, nil)
	hud:exitMinigameUI()
	isExiting = false
end

local function getClaimedLotId(): number?
	if typeof(shopState.lotId) == "number" then
		return shopState.lotId
	end
	local attr = localPlayer:GetAttribute("ClaimedLot")
	if typeof(attr) == "number" then
		return attr
	end
	return nil
end

local function getStageBonusRange(): number
	local stageDef = GameConfig.getBahayStage(shopState.houseStage or 1)
	if stageDef then
		return stageDef.bonusRange or 0
	end
	return 0
end

local function getCurrentMaxRangeStuds(): number
	local gearDef = getGearDefSafe(simState.equippedGearId)
	local gearBonus = if gearDef and typeof(gearDef.rangeBonus) == "number" then gearDef.rangeBonus else 0
	return GameConfig.getMaxRangeStuds(shopState.throwPower or 0, getStageBonusRange() + gearBonus)
end

local function isNearOwnBahay(pos: Vector3?): boolean
	local checkPos = pos
	if not checkPos then
		local _, _, hrp = getCharParts()
		if hrp then
			checkPos = hrp.Position
		end
	end
	if not checkPos then
		return false
	end
	local lotId = getClaimedLotId()
	if not lotId then
		return false
	end
	local lotDef = GameConfig.getResidentialLot(lotId)
	if not lotDef then
		return false
	end
	local dx = checkPos.X - lotDef.originPos.X
	local dz = checkPos.Z - lotDef.originPos.Z
	return (dx * dx + dz * dz) <= (65 * 65)
end

local function hasUnequippedOwnedTrophies(): boolean
	local trophies = shopState.trophies
	if not trophies then
		return false
	end
	local ownedCount = 0
	for _, entry in pairs(trophies) do
		if entry and entry.count > 0 then
			ownedCount += 1
		end
	end
	if ownedCount == 0 then
		return false
	end

	local lotId = getClaimedLotId()
	if not lotId then
		return true
	end
	local world = Workspace:FindFirstChild("BarangayWorld")
	local lotsRoot = if world then world:FindFirstChild("ResidentialLots") else nil
	local myLot = if lotsRoot then lotsRoot:FindFirstChild("Lot_" .. tostring(lotId)) else nil
	if not myLot then
		return true
	end

	local stageDef = GameConfig.getBahayStage(shopState.houseStage or 1)
	local maxSlots = if stageDef then stageDef.pedestalSlots else 2
	local placedCount = 0
	if displayedTrophies then
		placedCount = #displayedTrophies
	else
		for slotIdx = 1, maxSlots do
			local ped = myLot:FindFirstChild("LotPedestal_" .. tostring(slotIdx))
			if ped then
				local trophyAttr = ped:GetAttribute("TrophyId")
				local hasVisual = (ped:FindFirstChild("MountedTrophy") ~= nil)
					or (ped:FindFirstChild("TrophyVisual") ~= nil)
				if (typeof(trophyAttr) == "string" and trophyAttr ~= "") or hasVisual then
					placedCount += 1
				end
			end
		end
	end

	return placedCount < math.min(ownedCount, maxSlots) or ownedCount > placedCount
end

local function updateEquipBestVisibility(playerPos: Vector3?)
	local visible = false
	if not activeGame and not trainState.inTraining and not isExiting then
		visible = isNearOwnBahay(playerPos) or hasUnequippedOwnedTrophies()
	end
	if lastEquipBestVisible ~= visible then
		lastEquipBestVisible = visible
		hud:setEquipBestVisible(visible)
	end
end

local function updateRangeMaxBar(playerX: number?)
	if not rangeState.inOpenRange then
		return
	end
	local maxRangeStuds = getCurrentMaxRangeStuds()
	local firingLineZ = GameConfig.OpenRange.FiringLineZ
	local barZ = firingLineZ - maxRangeStuds
	local barY = GameConfig.OpenRange.BaseY + 0.35
	local barWidth = GameConfig.OpenRange.Width
	local halfWidth = barWidth * 0.5
	local zoneDef = getBiomeForDistSafe(math.max(0, maxRangeStuds - 1))

	local centerX = playerX
	if centerX == nil then
		local _, _, hrp = getCharParts()
		centerX = if hrp then hrp.Position.X else 0
	end
	local clampedCenterX = math.clamp(centerX :: number, -halfWidth + 16, halfWidth - 16)
	rangeState.lastBarCenterX = clampedCenterX

	if not rangeState.maxBarPart or not rangeState.maxBarPart.Parent then
		local bar = Instance.new("Part")
		bar.Name = "PersonalMaxRangeBar"
		bar.Size = Vector3.new(barWidth, 0.32, 0.72)
		bar.Material = Enum.Material.Neon
		bar.Transparency = 0.14
		bar.Anchored = true
		bar.CanCollide = false
		bar.CanTouch = false
		bar.CanQuery = false
		bar.Parent = rangeVisualsFolder
		rangeState.maxBarPart = bar
	end

	if #rangeState.maxArcParts < RANGE_ARC_SEGMENTS then
		for i = #rangeState.maxArcParts + 1, RANGE_ARC_SEGMENTS do
			local seg = Instance.new("Part")
			seg.Name = "PersonalMaxRangeArc_" .. tostring(i)
			seg.Material = Enum.Material.Neon
			seg.Transparency = 0.12
			seg.Anchored = true
			seg.CanCollide = false
			seg.CanTouch = false
			seg.CanQuery = false
			seg.Parent = rangeVisualsFolder
			rangeState.maxArcParts[i] = seg
		end
	end

	if not rangeState.maxBarEdgeAnchor or not rangeState.maxBarEdgeAnchor.Parent then
		local edgeAnchor = Instance.new("Part")
		edgeAnchor.Name = "PersonalMaxRangeEdgeAnchor"
		edgeAnchor.Size = Vector3.new(1.1, 3.6, 1.1)
		edgeAnchor.Material = Enum.Material.Neon
		edgeAnchor.Transparency = 0.2
		edgeAnchor.Anchored = true
		edgeAnchor.CanCollide = false
		edgeAnchor.CanTouch = false
		edgeAnchor.CanQuery = false
		edgeAnchor.Parent = rangeVisualsFolder
		rangeState.maxBarEdgeAnchor = edgeAnchor

		local bb = Instance.new("BillboardGui")
		bb.Name = "MaxRangeBillboard"
		bb.Size = UDim2.fromOffset(210, 34)
		bb.StudsOffset = Vector3.new(0, 3.2, 0)
		bb.AlwaysOnTop = true
		bb.MaxDistance = 320
		bb.Parent = edgeAnchor

		local pill = Instance.new("Frame")
		pill.Size = UDim2.fromScale(1, 1)
		pill.BackgroundColor3 = Color3.fromRGB(22, 24, 30)
		pill.BackgroundTransparency = 0.14
		pill.BorderSizePixel = 0
		pill.Parent = bb

		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 10)
		corner.Parent = pill

		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 2
		stroke.Color = GameConfig.Colors.SunYellow
		stroke.Parent = pill

		local lbl = Instance.new("TextLabel")
		lbl.Name = "MaxRangeText"
		lbl.BackgroundTransparency = 1
		lbl.Size = UDim2.fromScale(1, 1)
		lbl.Font = Enum.Font.FredokaOne
		lbl.TextColor3 = GameConfig.Colors.SunYellow
		lbl.TextStrokeColor3 = GameConfig.Colors.DarkOutline
		lbl.TextStrokeTransparency = 0
		lbl.TextSize = 18
		lbl.Parent = pill
		rangeState.maxBarLabel = lbl
	end

	if rangeState.maxBarPart then
		rangeState.maxBarPart.CFrame = CFrame.new(0, barY, barZ)
		rangeState.maxBarPart.Color = zoneDef.color
	end

	-- Crisp glowing ground arc centered on the player's lane with apex at barZ (never exceeding maxRangeStuds)
	local arcHalfSpan = math.clamp(maxRangeStuds * 0.42, 20, 44)
	local arcDepth = math.clamp(maxRangeStuds * 0.14, 4.5, 14)
	local arcY = GameConfig.OpenRange.BaseY + 0.24
	for i = 1, RANGE_ARC_SEGMENTS do
		local seg = rangeState.maxArcParts[i]
		if seg and seg.Parent then
			local t0 = ((i - 1) / RANGE_ARC_SEGMENTS) * 2 - 1
			local t1 = (i / RANGE_ARC_SEGMENTS) * 2 - 1
			local x0 = math.clamp(clampedCenterX + t0 * arcHalfSpan, -halfWidth + 2, halfWidth - 2)
			local x1 = math.clamp(clampedCenterX + t1 * arcHalfSpan, -halfWidth + 2, halfWidth - 2)
			local z0 = barZ + (t0 * t0) * arcDepth
			local z1 = barZ + (t1 * t1) * arcDepth
			local p0 = Vector3.new(x0, arcY, z0)
			local p1 = Vector3.new(x1, arcY, z1)
			local segVec = p1 - p0
			if segVec.Magnitude > 0.05 then
				seg.Size = Vector3.new(0.55, 0.26, segVec.Magnitude + 0.2)
				seg.CFrame = CFrame.lookAt((p0 + p1) * 0.5, p1)
				seg.Transparency = 0.12
			else
				seg.Transparency = 1
			end
			seg.Color = zoneDef.color
		end
	end

	-- Side-aligned edge anchor (laterally offset away from the center lane so it never blocks targets!)
	local lateralOffset = math.clamp(maxRangeStuds * 0.38, 20, 40)
	local edgeX = clampedCenterX + lateralOffset
	if edgeX > halfWidth - 10 then
		edgeX = clampedCenterX - lateralOffset
	end
	edgeX = math.clamp(edgeX, -halfWidth + 10, halfWidth - 10)
	if rangeState.maxBarEdgeAnchor then
		rangeState.maxBarEdgeAnchor.CFrame = CFrame.new(edgeX, GameConfig.OpenRange.BaseY + 1.8, barZ)
		rangeState.maxBarEdgeAnchor.Color = zoneDef.color
	end
	if rangeState.maxBarLabel then
		rangeState.maxBarLabel.Text = string.format("MAX RANGE: %dm", math.floor(maxRangeStuds + 0.5))
	end
end

local function leaveOpenRange(stepBack: boolean?)
	if not rangeState.inOpenRange and not rangeState.camActive then
		return
	end
	rangeState.inOpenRange = false
	rangeState.fireHeld = false
	rangeState.hitStopUntil = 0
	rangeState.aimUpStart = 0
	rangeState.hatchRevealActive = false
	rangeState.aimYaw = 0
	rangeState.aimPitch = -0.09
	rangeState.aimYawTarget = 0
	rangeState.aimPitchTarget = -0.09
	rangeState.usingTouchAim = false
	rangeState.camSequenceMode = "none"
	rangeState.camSeqFocusUntil = 0
	rangeState.palayokFovPunch = 0
	rangeState.palayokShakeAmp = 0
	rangeState.camSequenceToken += 1
	rangeState.lastHudDist = -1
	rangeState.lastHudZone = ""
	rangeState.lastHudZoomAlpha = -1
	rangeState.lastBarCenterX = math.huge
	rangeVisualsFolder:ClearAllChildren()
	rangeState.maxBarPart = nil
	rangeState.maxBarEdgeAnchor = nil
	rangeState.maxBarLabel = nil
	rangeState.aimRingPart = nil
	table.clear(rangeState.maxArcParts)
	if rangeState.throwPoseUntil > 0 then
		rangeState.throwPoseUntil = 0
	end
	resetCharacterPose(localPlayer.Character, true)
	if stepBack then
		rangeState.leaveCooldownUntil = os.clock() + 1.5
		local _, _, hrp = getCharParts()
		if hrp then
			local safeX = math.clamp(hrp.Position.X, -36, 36)
			local backPos = Vector3.new(safeX, GameConfig.OpenRange.BaseY + 3.2, -148)
			hrp.AssemblyLinearVelocity = Vector3.zero
			hrp.AssemblyAngularVelocity = Vector3.zero
			hrp.CFrame = CFrame.lookAt(backPos, Vector3.new(safeX, backPos.Y, -100))
		end
	end
	if rangeState.camActive then
		rangeState.camActive = false
	end
	local _, hum, hrp = getCharParts()
	restoreDefaultCamera(hum, hrp)
	local hudAny = hud :: any
	if type(hudAny.setScopeCrosshairPos) == "function" then
		hudAny:setScopeCrosshairPos(nil)
	end
	if type(hudAny.setRangeOverlay) == "function" then
		hudAny:setRangeOverlay(false)
	end
	if type(hudAny.setRangeHUD) == "function" then
		hudAny:setRangeHUD(false)
	end
end

local function isAnyModalOpen(): boolean
	if rangeState.hatchRevealActive then
		return true
	end
	local hudAny = hud :: any
	if type(hudAny.isGearShopOpen) == "function" and hudAny:isGearShopOpen() then
		return true
	end
	if type(hudAny.isMyTrophiesOpen) == "function" and hudAny:isMyTrophiesOpen() then
		return true
	end
	if type(hudAny.isDetailsOpen) == "function" and hudAny:isDetailsOpen() then
		return true
	end
	return hud:isShopOpen()
		or hud:isGamesOpen()
		or hud:isIndexOpen()
		or hud:isGachaOpen()
		or hud:isDisplayedOpen()
		or hud:isMapOpen()
		or hud:isStatsOpen()
end

local function triggerOpenRangeThrow()
	if not rangeState.inOpenRange or activeGame or trainState.inTraining or isExiting or isAnyModalOpen() then
		return
	end
	if not isShiftLockActive() and isPointerOverHud(getPointerGuiPos(nil)) then
		return
	end
	local now = os.clock()
	if now - rangeState.lastThrowAt < 0.28 then
		return
	end
	local char, _, hrp = getCharParts()
	if not char or not hrp then
		return
	end

	rangeState.lastThrowAt = now
	rangeState.throwPoseStart = now
	rangeState.throwPoseUntil = now + 0.46 -- 0.12s braced draw + 0.34s heavy recoil kick pose

	local firingLineZ = GameConfig.OpenRange.FiringLineZ
	local maxRangeStuds = getCurrentMaxRangeStuds()
	local minAllowedZ = firingLineZ - maxRangeStuds
	local halfRangeWidth = GameConfig.OpenRange.Width * 0.5
	local camera = Workspace.CurrentCamera
	local rayOrigin = hrp.Position + Vector3.new(0, 1.8, 0)
	local rayDir = hrp.CFrame.LookVector

	if camera then
		local vp = camera.ViewportSize
		local screenPos = if isShiftLockActive() or rangeState.usingTouchAim
			then Vector2.new(vp.X * 0.5, vp.Y * 0.5)
			else UserInputService:GetMouseLocation()
		local unitRay = camera:ViewportPointToRay(screenPos.X, screenPos.Y)
		rayOrigin = unitRay.Origin
		rayDir = unitRay.Direction
	end

	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.FilterDescendantsInstances = { char, vfxFolder, rangeVisualsFolder }

	local rayResult = Workspace:Raycast(rayOrigin, rayDir * 680, rayParams)
	local hitTarget: Instance? = nil
	local aimPoint: Vector3
	local groundY = GameConfig.OpenRange.BaseY

	if rayResult then
		aimPoint = rayResult.Position
		local candidate = findRangeTargetAncestor(rayResult.Instance)
		if candidate then
			local targetPos = getRangeTargetPosition(candidate)
			if targetPos and targetPos.Z >= minAllowedZ and rayResult.Position.Z >= minAllowedZ - 2.0 then
				hitTarget = candidate
			end
		end
	elseif rayDir.Y < -0.001 then
		local tGround = (groundY - rayOrigin.Y) / rayDir.Y
		if tGround > 0 then
			aimPoint = rayOrigin + rayDir * tGround
		else
			aimPoint = rayOrigin + rayDir * math.clamp(maxRangeStuds, 40, 520)
		end
	else
		aimPoint = rayOrigin + rayDir * math.clamp(maxRangeStuds, 40, 520)
	end

	-- Hard-clamp aim target strictly to maxRangeStuds (never exceeding firingLineZ - maxRangeStuds)
	if aimPoint.Z < minAllowedZ then
		if rayDir.Z < -0.001 then
			local tClamp = (minAllowedZ - rayOrigin.Z) / rayDir.Z
			if tClamp > 0 then
				local clamped = rayOrigin + rayDir * tClamp
				aimPoint = Vector3.new(
					math.clamp(clamped.X, -halfRangeWidth, halfRangeWidth),
					math.max(groundY + 0.4, clamped.Y),
					minAllowedZ
				)
			else
				aimPoint = Vector3.new(
					math.clamp(aimPoint.X, -halfRangeWidth, halfRangeWidth),
					math.max(groundY + 0.4, aimPoint.Y),
					minAllowedZ
				)
			end
		else
			aimPoint = Vector3.new(
				math.clamp(aimPoint.X, -halfRangeWidth, halfRangeWidth),
				math.max(groundY + 0.4, aimPoint.Y),
				minAllowedZ
			)
		end
		hitTarget = nil
	end

	local throwToken = sessionToken
	local isGold = shopState.owned["GoldenTsinelas"] == true
	local targetAtFire = hitTarget
	local targetPosAtFire = aimPoint

	-- Play snappy 0.12s braced draw before firing with muzzle flash, -4° FOV recoil snap & heavy recoil pose
	task.delay(0.12, function()
		if sessionToken ~= throwToken or activeGame or trainState.inTraining then
			return
		end
		local curChar, curHum, curHrp = getCharParts()
		if not curHrp then
			return
		end

		-- Energetic jump-hop on release!
		if curHum and curHum.FloorMaterial ~= Enum.Material.Air then
			local curVel = curHrp.AssemblyLinearVelocity
			curHrp.AssemblyLinearVelocity = Vector3.new(curVel.X, 24, curVel.Z)
		end

		local startPos = curHrp.Position + curHrp.CFrame.RightVector * 1.1 + Vector3.new(0, 1.3, 0)
		local endPos = targetPosAtFire
		if targetAtFire and targetAtFire.Parent then
			local livePos = getRangeTargetPosition(targetAtFire)
			if livePos and livePos.Z >= minAllowedZ then
				endPos = livePos
			else
				targetAtFire = nil
			end
		end
		if endPos.Z < minAllowedZ then
			endPos = Vector3.new(endPos.X, math.max(GameConfig.OpenRange.BaseY + 0.6, endPos.Y), minAllowedZ)
			targetAtFire = nil
		end

		-- Glowing 3D launcher muzzle flash at launcher tip + snappy -4° camera FOV recoil snap on every shot!
		local shotVec = endPos - startPos
		local shotDir = if shotVec.Magnitude > 0.05 then shotVec.Unit else curHrp.CFrame.LookVector
		local heldGear = if curChar then curChar:FindFirstChild("FiestaHeldGear") else nil
		local muzzlePos = startPos + shotDir * 1.25
		if heldGear and heldGear:IsA("Model") and heldGear.PrimaryPart then
			muzzlePos = heldGear.PrimaryPart.Position + shotDir * 1.15
		end
		local gearDef = getGearDefSafe(simState.equippedGearId)
		local muzzleColor: Color3 = if gearDef and typeof(gearDef.accentColor) == "Color3"
			then gearDef.accentColor
			elseif isGold then GameConfig.Colors.SunYellow
			else GameConfig.Colors.SkyBlue
		spawnMuzzleFlash(muzzlePos, shotDir, muzzleColor)
		triggerFovPop(-4.0)

		-- Reset character pose smoothly right after 0.34s heavy recoil recovery
		task.delay(0.36, function()
			if os.clock() >= rangeState.throwPoseUntil then
				rangeState.throwPoseUntil = 0
				if not rangeState.inOpenRange then
					resetCharacterPose(curChar)
				end
			end
		end)

		spawnRangeCometProjectile(startPos, endPos, muzzleColor, isGold, nil, function()
			if targetAtFire and targetAtFire.Parent then
				rangeState.lastImpactPos = endPos
				spawnRangeTargetHitReaction(endPos, targetAtFire, muzzleColor)
				local distFromLine = math.max(0, GameConfig.OpenRange.FiringLineZ - endPos.Z)
				local rawTrophyAttr = targetAtFire:GetAttribute("TrophyId") or targetAtFire:GetAttribute("TargetTrophyId")
				local targetTrophyId: string? = if typeof(rawTrophyAttr) == "string" and rawTrophyAttr ~= ""
					then rawTrophyAttr
					else nil
				remotes.RangeHit:FireServer(distFromLine, targetTrophyId)
			else
				-- True miss on empty grass: spawn turf/dirt puff + brief "MISS!" cue, do NOT fire a fake hit!
				rangeState.lastImpactPos = endPos
				spawnRangeTurfPuffVFX(endPos)
			end
		end)
	end)
end

local function stepOpenRange(dt: number, char: Model?, hrp: BasePart)
	local pos = hrp.Position
	local now = os.clock()
	local insideNow = false
	if now >= rangeState.leaveCooldownUntil then
		insideNow = (pos.Z <= -158) and (math.abs(pos.X) <= 135)
		if not insideNow then
			local rampPart = getWorldBoothPart("OpenFiestaRange", "RangeEntryRamp")
			local deckPart = getWorldBoothPart("OpenFiestaRange", "FiringDeck")
			if rampPart then
				local rdx = pos.X - rampPart.Position.X
				local rdz = pos.Z - rampPart.Position.Z
				if math.abs(rdx) <= (rampPart.Size.X * 0.5 + 3) and math.abs(rdz) <= (rampPart.Size.Z * 0.5 + 3) and math.abs(pos.Y - rampPart.Position.Y) < 10 then
					insideNow = true
				end
			end
			if not insideNow and deckPart then
				local ddx = pos.X - deckPart.Position.X
				local ddz = pos.Z - deckPart.Position.Z
				if math.abs(ddx) <= (deckPart.Size.X * 0.5 + 3) and math.abs(ddz) <= (deckPart.Size.Z * 0.5 + 3) and math.abs(pos.Y - deckPart.Position.Y) < 10 then
					insideNow = true
				end
			end
		end
	end

	if insideNow then
		if not isGameUnlocked("OpenRange") then
			if rangeState.inOpenRange or rangeState.camActive then
				leaveOpenRange(false)
			end
			if now >= simState.rangeLockToastUntil then
				simState.rangeLockToastUntil = now + 1.8
				hud:showToast("Unlock Palo Sebo & Open Fiesta Range in GAMES first!", GameConfig.Colors.FiestaRed)
			end
			local safeX = math.clamp(pos.X, -42, 42)
			local nudgePos = Vector3.new(safeX, GameConfig.OpenRange.BaseY + 3.2, -148)
			hrp.AssemblyLinearVelocity = Vector3.zero
			hrp.AssemblyAngularVelocity = Vector3.zero
			hrp.CFrame = CFrame.lookAt(nudgePos, Vector3.new(safeX, nudgePos.Y, -100))
			rangeState.leaveCooldownUntil = now + 1.0
			return
		end

		if not rangeState.inOpenRange then
			dismissOnboardingTutorial(localPlayer, hud)
			rangeState.inOpenRange = true
			rangeState.aimUpStart = now
			rangeState.aimYaw = 0
			rangeState.aimPitch = -0.09
			rangeState.aimYawTarget = 0
			rangeState.aimPitchTarget = -0.09
			rangeState.usingTouchAim = false
			rangeState.camSequenceMode = "none"
			rangeState.camSeqFocusUntil = 0
			simState.hotbarSlot = 1
			attachHeldGearModel(char, simState.equippedGearId)
			local hudAny = hud :: any
			if type(hudAny.setHotbarSelection) == "function" then
				hudAny:setHotbarSelection(1)
			end
			updateRangeMaxBar(pos.X)
		end

		-- Smooth W (zoom in) / S (zoom out) zoom slider control (10..48 studs)
		if not isAnyModalOpen() and not UserInputService:GetFocusedTextBox() then
			local zoomSpeed = 28
			if UserInputService:IsKeyDown(Enum.KeyCode.W) then
				rangeState.zoomTarget = math.clamp(rangeState.zoomTarget - dt * zoomSpeed, RANGE_ZOOM_MIN, RANGE_ZOOM_MAX)
			end
			if UserInputService:IsKeyDown(Enum.KeyCode.S) then
				rangeState.zoomTarget = math.clamp(rangeState.zoomTarget + dt * zoomSpeed, RANGE_ZOOM_MIN, RANGE_ZOOM_MAX)
			end
		end

		rangeState.zoomDist += (rangeState.zoomTarget - rangeState.zoomDist) * math.clamp(dt * 10, 0, 1)
		local distNorm = math.clamp((rangeState.zoomDist - RANGE_ZOOM_MIN) / (RANGE_ZOOM_MAX - RANGE_ZOOM_MIN), 0, 1)
		local zoomAlpha = 1 - distNorm -- 1.0 = W zoomed in, 0.0 = S zoomed out
		rangeState.zoomAlpha = zoomAlpha

		local maxRangeStuds = getCurrentMaxRangeStuds()
		local distPastLine = math.max(0, GameConfig.OpenRange.FiringLineZ - pos.Z)
		local biomeDef = getBiomeForDistSafe(math.max(distPastLine, math.min(maxRangeStuds - 1, 20)))
		local biomeName = if biomeDef and typeof(biomeDef.name) == "string" then biomeDef.name else "Barangay Yard"
		local roundedMax = math.floor(maxRangeStuds + 0.5)
		local zoomChanged = math.abs(zoomAlpha - rangeState.lastHudZoomAlpha) > 0.008

		if roundedMax ~= rangeState.lastHudDist or biomeName ~= rangeState.lastHudZone or zoomChanged then
			rangeState.lastHudDist = roundedMax
			rangeState.lastHudZone = biomeName
			rangeState.lastHudZoomAlpha = zoomAlpha
			local hudAny = hud :: any
			if type(hudAny.setRangeOverlay) == "function" then
				hudAny:setRangeOverlay(true, biomeName, zoomAlpha)
			end
			if type(hudAny.setRangeHUD) == "function" then
				hudAny:setRangeHUD(true, maxRangeStuds, biomeName)
			end
			updateRangeMaxBar(pos.X)
		elseif math.abs(pos.X - rangeState.lastBarCenterX) > 2.5 then
			updateRangeMaxBar(pos.X)
		end

		-- Scoped Aim Range Camera (mouse/touch aim + W/S zoom rail + FOV 70 -> 36) & Bullet-Time Projectile Follow
		local camera = Workspace.CurrentCamera
		if camera then
			rangeState.camActive = true
			if camera.CameraType ~= Enum.CameraType.Scriptable then
				camera.CameraType = Enum.CameraType.Scriptable
			end
			local scopedBaseFov = DEFAULT_FOV + (RANGE_SCOPED_FOV_MIN - DEFAULT_FOV) * zoomAlpha

			if rangeState.camSequenceMode == "bulletTime" then
				local seqElapsed = now - rangeState.camSeqStart
				local seqDur = BULLET_TIME_DURATION_SEC
				local seqT = math.clamp(seqElapsed / seqDur, 0, 1)
				local arcY = math.sin(seqT * math.pi) * rangeState.camSeqArcHeight
				local projPos = rangeState.camSeqStartPos:Lerp(rangeState.camSeqEndPos, seqT) + Vector3.new(0, arcY, 0)
				local diff = rangeState.camSeqEndPos - rangeState.camSeqStartPos
				local flightDir = if diff.Magnitude > 0.1 then diff.Unit else Vector3.new(0, 0, -1)
				local sideRaw = flightDir:Cross(Vector3.yAxis)
				local sideUnit = if sideRaw.Magnitude > 0.05 then sideRaw.Unit else Vector3.xAxis
				local swoopPos = projPos
					- flightDir * (10 + (1 - seqT) * 4.5)
					+ Vector3.new(0, 4.2 + (1 - seqT) * 2.4, 0)
					+ sideUnit * (3.2 * math.sin(seqT * math.pi))
				local swoopLook = projPos:Lerp(rangeState.camSeqEndPos, 0.42)
				camera.CFrame = camera.CFrame:Lerp(CFrame.lookAt(swoopPos, swoopLook), math.clamp(dt * 20, 0, 1))
				local btFov = 54 + seqT * 4
				camera.FieldOfView += (btFov - camera.FieldOfView) * math.clamp(dt * 14, 0, 1)
				if seqElapsed >= seqDur then
					rangeState.camSequenceMode = "palayokFocus"
					rangeState.camSeqFocusStart = now
				end
			elseif rangeState.camSequenceMode == "palayokFocus" then
				if not rangeState.hatchRevealActive and now >= rangeState.camSeqFocusUntil then
					rangeState.camSequenceMode = "none"
				else
					local tierId = rangeState.camSeqSizeTier
					local targetBack = 14
					local targetHeight = 6.5
					local targetLookY = 2.8
					local focusFov = 56
					if tierId == "Colossal" then
						targetBack = 14 + 26
						targetHeight = 19.5
						targetLookY = 9.5
						focusFov = 68
					elseif tierId == "Gigantic" then
						targetBack = 14 + 16
						targetHeight = 14.5
						targetLookY = 6.5
						focusFov = 64
					elseif tierId == "Massive" or tierId == "Huge" then
						targetBack = 18
						targetHeight = 8.5
						targetLookY = 3.8
						focusFov = 58
					end
					local focusElapsed = math.max(0, now - rangeState.camSeqFocusStart)
					local rampT = math.clamp(focusElapsed / 0.85, 0, 1)
					local smoothRamp = 1 - (1 - rampT) * (1 - rampT)
					local curBack = 14 + (targetBack - 14) * smoothRamp
					local curHeight = 6.5 + (targetHeight - 6.5) * smoothRamp
					local curLookY = 2.8 + (targetLookY - 2.8) * smoothRamp
					local orbitX = math.sin(focusElapsed * 0.85) * 3.5
					local groundY = GameConfig.OpenRange.BaseY
					local focusCamPos = Vector3.new(
						rangeState.camSeqEndPos.X + orbitX,
						groundY + curHeight,
						rangeState.camSeqEndPos.Z + curBack
					)
					local focusLookAt = Vector3.new(
						rangeState.camSeqEndPos.X,
						groundY + curLookY,
						rangeState.camSeqEndPos.Z
					)
					rangeState.palayokFovPunch += (0 - rangeState.palayokFovPunch) * math.clamp(dt * 11, 0, 1)
					if math.abs(rangeState.palayokFovPunch) < 0.03 then
						rangeState.palayokFovPunch = 0
					end
					rangeState.palayokShakeAmp *= math.exp(-dt * 14)
					if rangeState.palayokShakeAmp < 0.005 then
						rangeState.palayokShakeAmp = 0
					end
					rangeState.palayokShakePhase += dt * 52
					if now >= rangeState.hitStopUntil then
						local shakeAmp = rangeState.palayokShakeAmp
						local shakeCF = if shakeAmp > 0
							then CFrame.new(
								math.sin(rangeState.palayokShakePhase * 1.13) * shakeAmp,
								math.cos(rangeState.palayokShakePhase * 1.47) * shakeAmp * 0.72,
								0
							) * CFrame.Angles(0, 0, math.sin(rangeState.palayokShakePhase * 0.91) * shakeAmp * 0.025)
							else CFrame.identity
						camera.CFrame = camera.CFrame:Lerp(CFrame.lookAt(focusCamPos, focusLookAt), math.clamp(dt * 6, 0, 1)) * shakeCF
						local punchedFov = math.clamp(focusFov + rangeState.palayokFovPunch, 36, 86)
						camera.FieldOfView += (punchedFov - camera.FieldOfView) * math.clamp(dt * 14, 0, 1)
					end
				end
			end

			if rangeState.camSequenceMode == "none" then
				local vp = camera.ViewportSize
				local pointerOverHudNow = isPointerOverHud(getPointerGuiPos(nil))
				local screenPos = if isShiftLockActive() or rangeState.usingTouchAim
					then Vector2.new(vp.X * 0.5, vp.Y * 0.5)
					else UserInputService:GetMouseLocation()
				if not isAnyModalOpen() and not pointerOverHudNow and not rangeState.usingTouchAim and not isShiftLockActive() then
					if vp.X > 1 and vp.Y > 1 then
						local nx = math.clamp((screenPos.X / vp.X - 0.5) * 2, -1, 1)
						local ny = math.clamp((screenPos.Y / vp.Y - 0.5) * 2, -1, 1)
						rangeState.aimYawTarget = math.clamp(-nx * 0.42, -0.58, 0.58)
						rangeState.aimPitchTarget = math.clamp(-0.09 - ny * 0.22, -0.38, 0.18)
					end
				end
				rangeState.aimYaw += (rangeState.aimYawTarget - rangeState.aimYaw) * math.clamp(dt * 14, 0, 1)
				rangeState.aimPitch += (rangeState.aimPitchTarget - rangeState.aimPitch) * math.clamp(dt * 14, 0, 1)

				-- Unobstructed firing-deck scoped camera cleanly forward of player head/shoulders & deck flags
				local firingLineZ = GameConfig.OpenRange.FiringLineZ
				local floorTopY = GameConfig.Plaza.FloorTopY
				local halfW = GameConfig.OpenRange.Width * 0.48
				local camX = math.clamp(pos.X + 1.4, -halfW + 4, halfW - 4)
				local camY = floorTopY + 8.5 + distNorm * 3.5
				local camZ = math.min(pos.Z - 4.0, firingLineZ - 4.0) - zoomAlpha * 2.5
				local desiredCamPos = Vector3.new(camX, camY, camZ)
				local desiredCF = CFrame.new(desiredCamPos)
					* CFrame.Angles(0, rangeState.aimYaw, 0)
					* CFrame.Angles(rangeState.aimPitch, 0, 0)
				camera.CFrame = camera.CFrame:Lerp(desiredCF, math.clamp(dt * 14, 0, 1))
				local targetFov = math.clamp(scopedBaseFov + fovPopOffset, 28, 85)
				camera.FieldOfView += (targetFov - camera.FieldOfView) * math.clamp(dt * 16, 0, 1)

				-- Snappy 1:1 crosshair tracking (zero sluggish lag)
				local hudAny = hud :: any
				if type(hudAny.setScopeCrosshairPos) == "function" then
					hudAny:setScopeCrosshairPos(screenPos)
				end

				-- True viewport raycast -> visual ground aim ring clamped cleanly at maxRangeStuds
				if not rangeState.aimRingPart or not rangeState.aimRingPart.Parent then
					local ring = Instance.new("Part")
					ring.Name = "OpenRangeAimRing"
					ring.Shape = Enum.PartType.Cylinder
					ring.Size = Vector3.new(0.18, 4.2, 4.2)
					ring.Material = Enum.Material.Neon
					ring.Transparency = 0.25
					ring.Anchored = true
					ring.CanCollide = false
					ring.CanTouch = false
					ring.CanQuery = false
					ring.Parent = rangeVisualsFolder
					rangeState.aimRingPart = ring
				end
				local aimRing = rangeState.aimRingPart
				if aimRing then
					local minAllowedZ = firingLineZ - maxRangeStuds
					local groundY = GameConfig.OpenRange.BaseY
					local unitRay = camera:ViewportPointToRay(screenPos.X, screenPos.Y)
					local aimParams = RaycastParams.new()
					aimParams.FilterType = Enum.RaycastFilterType.Exclude
					local excludeList: { Instance } = { vfxFolder, rangeVisualsFolder }
					if char then
						table.insert(excludeList, char)
					end
					aimParams.FilterDescendantsInstances = excludeList
					local aimHit = Workspace:Raycast(unitRay.Origin, unitRay.Direction * 680, aimParams)
					local aimPos: Vector3
					local onTarget = false
					local clampedOut = false
					if aimHit then
						aimPos = aimHit.Position
						local hitTarget = findRangeTargetAncestor(aimHit.Instance)
						if hitTarget then
							local tPos = getRangeTargetPosition(hitTarget)
							if tPos and tPos.Z >= minAllowedZ then
								onTarget = true
								aimPos = Vector3.new(tPos.X, groundY + 0.18, tPos.Z)
							end
						end
					elseif unitRay.Direction.Y < -0.001 then
						local tG = (groundY - unitRay.Origin.Y) / unitRay.Direction.Y
						aimPos = if tG > 0
							then (unitRay.Origin + unitRay.Direction * tG)
							else (unitRay.Origin + unitRay.Direction * math.clamp(maxRangeStuds, 30, 480))
					else
						aimPos = unitRay.Origin + unitRay.Direction * math.clamp(maxRangeStuds, 30, 480)
					end
					if aimPos.Z < minAllowedZ then
						clampedOut = true
						onTarget = false
						if unitRay.Direction.Z < -0.001 then
							local tC = (minAllowedZ - unitRay.Origin.Z) / unitRay.Direction.Z
							if tC > 0 then
								aimPos = unitRay.Origin + unitRay.Direction * tC
							end
						end
					end
					local ringX = math.clamp(aimPos.X, -halfW, halfW)
					local ringZ = math.clamp(aimPos.Z, minAllowedZ, firingLineZ - 1.5)
					aimRing.Transparency = 0.25
					aimRing.Size = if onTarget then Vector3.new(0.22, 5.2, 5.2) else Vector3.new(0.18, 3.8, 3.8)
					aimRing.Color = if onTarget
						then GameConfig.Colors.LeafGreen
						elseif clampedOut then GameConfig.Colors.FiestaRed
						else GameConfig.Colors.SkyBlue
					aimRing.CFrame = CFrame.new(ringX, groundY + 0.18, ringZ) * CFrame.Angles(0, 0, math.pi * 0.5)
				end
			else
				local hudAny = hud :: any
				if type(hudAny.setScopeCrosshairPos) == "function" then
					hudAny:setScopeCrosshairPos(nil)
				end
				if rangeState.aimRingPart then
					rangeState.aimRingPart.Transparency = 1
				end
			end
		end

		if rangeState.fireHeld and not isAnyModalOpen() and not UserInputService:GetFocusedTextBox() then
			if isShiftLockActive() or not isPointerOverHud(getPointerGuiPos(nil)) then
				triggerOpenRangeThrow()
			end
		end
	elseif rangeState.inOpenRange or rangeState.camActive then
		leaveOpenRange(false)
	end

	-- Update Tirador braced draw -> dramatic heavy recoil kick OR snappy 0.25s weapon-raise / aim-up Motor6D pose
	if rangeState.throwPoseUntil > 0 then
		if now < rangeState.throwPoseUntil then
			local elapsed = now - rangeState.throwPoseStart
			if elapsed <= 0.12 then
				local w = math.clamp(elapsed / 0.12, 0, 1)
				setFullBodyPose(buildPitcherThrowPose(true, w * 0.65), 30)
			else
				local f = math.clamp((elapsed - 0.12) / 0.34, 0, 1)
				setFullBodyPose(buildRangeRecoilPose(f), 40)
			end
		else
			rangeState.throwPoseUntil = 0
			if not rangeState.inOpenRange then
				resetCharacterPose(char)
			end
		end
	elseif rangeState.inOpenRange then
		local aimProgress = math.clamp((now - rangeState.aimUpStart) / 0.25, 0, 1)
		setFullBodyPose(buildRangeAimUpPose(aimProgress, math.sin(now * 3.5)), 24)
	end
end

local function launchTrainingThrow(isBonus: boolean)
	local geo = GameConfig.ZoneGeometry.TrainingCorner
	local fwdFlat = Vector3.new(trainState.targetPos.X - trainState.standPos.X, 0, trainState.targetPos.Z - trainState.standPos.Z)
	local fwdUnit = if fwdFlat.Magnitude > 0.1 then fwdFlat.Unit else Vector3.new(-1, 0, 0)
	local rightUnit = fwdUnit:Cross(Vector3.new(0, 1, 0))
	local startPos = trainState.standPos + fwdUnit * 1.5 + Vector3.new(0, 0.4, 0)
	local endPos = trainState.targetPos
		- fwdUnit * 0.5
		+ Vector3.new(0, 4.2, 0)
		+ rightUnit * (if isBonus then 0 else (math.random() - 0.5) * 2.2)

	trainState.throwAnim = 1.0
	trainState.repCounter += 1
	remotes.TrainPower:FireServer(isBonus)

	local slipper = Instance.new("Part")
	slipper.Name = "TrainingTsinelas"
	slipper.Size = Vector3.new(2.8, 0.55, 1.3)
	slipper.Color = if isBonus then GameConfig.Colors.SunYellow else GameConfig.Colors.SkyBlue
	slipper.Material = Enum.Material.Neon
	slipper.Anchored = true
	slipper.CanCollide = false
	slipper.CFrame = CFrame.new(startPos)
	slipper.Parent = vfxFolder
	Debris:AddItem(slipper, 0.55)

	local token = sessionToken
	task.spawn(function()
		local elapsed = 0
		local duration = 0.28
		while elapsed < duration and slipper.Parent do
			local dt = RunService.RenderStepped:Wait()
			elapsed += dt
			local t = math.clamp(elapsed / duration, 0, 1)
			local arcY = math.sin(t * math.pi) * 2.6
			slipper.CFrame = CFrame.new(startPos:Lerp(endPos, t) + Vector3.new(0, arcY, 0)) * CFrame.Angles(0, t * 12, 0)
		end
		if slipper.Parent then
			slipper:Destroy()
		end
		if sessionToken ~= token or not trainState.inTraining then
			return
		end
		local dummyDef = getDummyStageSafe(simState.dummyStage)
		local baseGain = tonumber(dummyDef and dummyDef.gainPerShot) or geo.AutoGainPerThrow
		local gain = if isBonus then baseGain * 2 else baseGain
		spawnBurst(
			endPos,
			if isBonus then 12 else 5,
			if isBonus
				then { GameConfig.Colors.SunYellow, GameConfig.Colors.FiestaRed, GameConfig.Colors.White }
				else { GameConfig.Colors.SkyBlue, GameConfig.Colors.SunYellow },
			if isBonus then 18 else 11,
			0.75,
			0.8
		)
		if isBonus then
			spawnAirRing(endPos, GameConfig.Colors.SunYellow, 1.8, 8.5, 0.35)
			triggerFovPop(4.5)
		else
			triggerFovPop(1.8)
		end
		spawnFloatingTextCue(
			endPos,
			if isBonus then string.format("+%d RANGE (x2!)", gain) else string.format("+%d RANGE", gain),
			if isBonus then GameConfig.Colors.SunYellow else GameConfig.Colors.SkyBlue,
			true
		)
	end)
end

local function exitTraining()
	if not trainState.inTraining then
		return
	end
	trainState.inTraining = false
	sessionToken += 1
	trainState.cooldownUntil = os.clock() + 2.5
	trainState.bonusVisible = false
	fovPopOffset = 0
	clearClientVFX()

	local char, hum, hrp = getCharParts()
	resetCharacterPose(char, true)
	local saved = savedMovementState
	savedMovementState = nil

	if hum then
		hum.PlatformStand = false
		if saved then
			hum.UseJumpPower = saved.useJumpPower
			hum.WalkSpeed = saved.walkSpeed
			hum.JumpPower = saved.jumpPower
			hum.JumpHeight = saved.jumpHeight
			hum.AutoRotate = saved.autoRotate
		else
			hum.WalkSpeed = if shopState.equipped["TurboBoots"] then 24 else 16
			hum.JumpPower = 50
			hum.JumpHeight = 7.2
			hum.AutoRotate = true
		end
		hum.CameraOffset = Vector3.zero
	end

	if hrp then
		hrp.Anchored = false
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
		if trainState.exitCF then
			hrp.CFrame = trainState.exitCF
		else
			local padPos = GameConfig.ZoneGeometry.TrainingCorner.PadPos
			local courtCenter = GameConfig.Environment.CourtCenter
			local flatDir = Vector3.new(courtCenter.X - padPos.X, 0, courtCenter.Z - padPos.Z)
			local exitPos = padPos + (if flatDir.Magnitude > 0.1 then flatDir.Unit * 16 else Vector3.new(-16, 0, 0))
			local safePos = Vector3.new(exitPos.X, GameConfig.Plaza.FloorTopY + 3.5, exitPos.Z)
			hrp.CFrame = CFrame.lookAt(safePos, Vector3.new(courtCenter.X, safePos.Y, courtCenter.Z))
		end
	end
	trainState.activeLotId = nil
	trainState.exitCF = nil

	restoreDefaultCamera(hum, hrp)

	local hudAny = hud :: any
	if type(hudAny.setTrainingOverlay) == "function" then
		hudAny:setTrainingOverlay(false)
	end
	hud:exitTrainingUI()
end

local function enterTraining(lotId: number?)
	if trainState.inTraining or activeGame or isExiting then
		return
	end
	dismissOnboardingTutorial(localPlayer, hud)
	leaveOpenRange()
	local _, hum, hrp = getCharParts()
	if not hum or not hrp then
		return
	end

	trainState.inTraining = true
	updateEquipBestVisibility(nil)
	sessionToken += 1
	trainState.autoTimer = 0.25
	trainState.bonusTimer = 1.6
	trainState.bonusVisible = false
	trainState.throwAnim = 0
	trainState.workoutClock = 0
	trainState.repCounter = 0
	fovPopOffset = 0
	clearClientVFX()

	savedMovementState = {
		walkSpeed = hum.WalkSpeed,
		jumpPower = hum.JumpPower,
		jumpHeight = hum.JumpHeight,
		useJumpPower = hum.UseJumpPower,
		autoRotate = hum.AutoRotate,
		cameraOffset = hum.CameraOffset,
	}

	hum.PlatformStand = false
	hum.WalkSpeed = 0
	hum.JumpPower = 0
	hum.JumpHeight = 0
	hum.AutoRotate = true
	hrp.Anchored = true
	hrp.AssemblyLinearVelocity = Vector3.zero
	hrp.AssemblyAngularVelocity = Vector3.zero

	local geo = GameConfig.ZoneGeometry.TrainingCorner
	local standPos = geo.StandPos
	local targetPos = geo.TargetPos
	trainState.activeLotId = lotId
	trainState.exitCF = nil

	if lotId then
		local lotDef = GameConfig.getResidentialLot(lotId)
		if lotDef then
			trainState.exitCF = lotDef.homeReturnCFrame
			local world = Workspace:FindFirstChild("BarangayWorld")
			local lotsRoot = if world then world:FindFirstChild("ResidentialLots") else nil
			local myLot = if lotsRoot then lotsRoot:FindFirstChild("Lot_" .. tostring(lotId)) else nil
			local lotTrainPad = if myLot then myLot:FindFirstChild("LotTrainPad", true) else nil
			local trainerModel = if myLot
				then (
					myLot:FindFirstChild("LotDummyBench")
					or myLot:FindFirstChild("PlotTrainer")
					or myLot:FindFirstChild("PlotTrainer_" .. tostring(lotId))
				)
				else nil
			local trainerPad = if lotTrainPad and lotTrainPad:IsA("BasePart")
				then lotTrainPad
				elseif trainerModel
				then (
					trainerModel:FindFirstChild("LotTrainPad")
					or trainerModel:FindFirstChild("TrainerPad")
					or trainerModel:FindFirstChild("EntryPad")
				)
				else nil
			local padPos = if trainerPad and trainerPad:IsA("BasePart")
				then trainerPad.Position
				else lotDef.trainerPos
			standPos = Vector3.new(padPos.X, GameConfig.Plaza.FloorTopY + 3, padPos.Z)

			local foundTargetPart: BasePart? = nil
			local dummyModel = if myLot then myLot:FindFirstChild("LotDummyModel", true) else nil
			if dummyModel then
				if dummyModel:IsA("Model") and dummyModel.PrimaryPart then
					foundTargetPart = dummyModel.PrimaryPart
				elseif dummyModel:IsA("BasePart") then
					foundTargetPart = dummyModel
				else
					local first = dummyModel:FindFirstChildWhichIsA("BasePart", true)
					if first then
						foundTargetPart = first
					end
				end
			end
			if not foundTargetPart and trainerModel then
				for _, targetName in ipairs({ "LotDummyModel", "TargetBoard", "TrainingTarget", "Bullseye", "Target", "Dummy", "TrainerTarget" }) do
					local candidate = trainerModel:FindFirstChild(targetName, true)
					if candidate and candidate:IsA("BasePart") then
						foundTargetPart = candidate
						break
					end
				end
			end
			if foundTargetPart then
				targetPos = Vector3.new(foundTargetPart.Position.X, GameConfig.Plaza.FloorTopY, foundTargetPart.Position.Z)
			else
				local lotCF = CFrame.lookAt(lotDef.originPos, lotDef.lookAtPos)
				local inwardPos = (lotCF * CFrame.new(22, GameConfig.Plaza.FloorTopY, -24)).Position
				targetPos = Vector3.new(inwardPos.X, GameConfig.Plaza.FloorTopY, inwardPos.Z)
			end
		end
	end

	trainState.standPos = standPos
	trainState.targetPos = targetPos

	local lookFlat = Vector3.new(targetPos.X, standPos.Y, targetPos.Z)
	local fwdFlat = lookFlat - standPos
	local fwdUnit = if fwdFlat.Magnitude > 0.1 then fwdFlat.Unit else Vector3.new(-1, 0, 0)
	local rightUnit = fwdUnit:Cross(Vector3.new(0, 1, 0))
	hrp.CFrame = CFrame.lookAt(standPos, lookFlat)
	frameInitialThirdPersonCamera(
		Workspace.CurrentCamera,
		hum,
		Vector3.new(1.8, 1.8, 0),
		CFrame.lookAt(standPos - fwdUnit * 11 + rightUnit * 4.5 + Vector3.new(0, 5.5, 0), targetPos + Vector3.new(0, 4.2, 0))
	)

	local curRange = getCurrentMaxRangeStuds()
	local nextBiomeName, nextBiomeRange = getNextBiomeSafe(curRange)
	local hudAny = hud :: any
	if type(hudAny.setTrainingOverlay) == "function" then
		hudAny:setTrainingOverlay(true, curRange, nextBiomeName, nextBiomeRange)
	end
	hud:enterTrainingUI(shopState.throwPower or 0)
end

local function stepTraining(dt: number, _char: Model?, hum: Humanoid, hrp: BasePart, camera: Camera?)
	if not trainState.inTraining then
		return
	end
	local geo = GameConfig.ZoneGeometry.TrainingCorner
	local now = os.clock()
	trainState.workoutClock += dt

	trainState.autoTimer -= dt
	if trainState.autoTimer <= 0 then
		trainState.autoTimer = geo.AutoIntervalSeconds
		launchTrainingThrow(false)
	end

	if trainState.bonusVisible and now >= trainState.bonusHideAt then
		trainState.bonusVisible = false
		hud:setTrainingBonusVisible(false)
	elseif not trainState.bonusVisible then
		trainState.bonusTimer -= dt
		if trainState.bonusTimer <= 0 then
			trainState.bonusVisible = true
			trainState.bonusHideAt = now + 2.4
			trainState.bonusTimer = 2.6 + math.random() * 1.4
			local rx = 0.34 + math.random() * 0.36
			local ry = 0.28 + math.random() * 0.24
			hud:setTrainingBonusVisible(true, rx, ry)
		end
	end

	-- Continuous rhythmic exaggerated workout reps: crisp windup -> explosive whip -> squash landing curves!
	local repStyle = (math.floor(trainState.repCounter / 3) % 3) + 1
	local hopOffsetY = 0
	if trainState.throwAnim > 0 then
		trainState.throwAnim = math.max(0, trainState.throwAnim - dt * 2.4)
	end

	if repStyle == 1 then
		-- Style 1: Rapid Power Throws (deep coiled windup -> explosive whip + hop -> accented squash landing)
		if trainState.throwAnim > 0.62 then
			local w = math.clamp((1 - trainState.throwAnim) / 0.38, 0, 1)
			setFullBodyPose(buildPitcherThrowPose(true, w * w), 28)
		elseif trainState.throwAnim > 0.26 then
			local f = math.clamp((0.62 - trainState.throwAnim) / 0.36, 0, 1)
			hopOffsetY = math.sin(f * math.pi) * 1.15
			setFullBodyPose(buildPitcherThrowPose(false, f), 36)
		elseif trainState.throwAnim > 0 then
			local landT = math.clamp((0.26 - trainState.throwAnim) / 0.26, 0, 1)
			local sq = math.sin(landT * math.pi)
			hopOffsetY = -sq * 0.48
			setFullBodyPose({
				waist = Vector3.new(math.rad(-14 - 22 * sq), math.rad(16 * (1 - landT)), math.rad(8 * sq)),
				neck = Vector3.new(math.rad(14 * sq), 0, 0),
				rightShoulder = Vector3.new(math.rad(34 - 46 * sq), 0, math.rad(-26 - 18 * sq)),
				leftShoulder = Vector3.new(math.rad(28 - 42 * sq), 0, math.rad(26 + 18 * sq)),
				rightHip = Vector3.new(math.rad(24 + 46 * sq), 0, 0),
				leftHip = Vector3.new(math.rad(28 + 48 * sq), 0, 0),
				rightKnee = Vector3.new(math.rad(-32 - 58 * sq), 0, 0),
				leftKnee = Vector3.new(math.rad(-36 - 60 * sq), 0, 0),
			}, 30)
		else
			local bob = math.sin(trainState.workoutClock * 9.5)
			setFullBodyPose({
				waist = Vector3.new(math.rad(-12), math.rad(-18 + bob * 10), 0),
				rightShoulder = Vector3.new(math.rad(-38 + bob * 20), 0, math.rad(-22)),
				leftShoulder = Vector3.new(math.rad(58 - bob * 14), 0, math.rad(18)),
				rightHip = Vector3.new(math.rad(20), 0, 0),
				leftHip = Vector3.new(math.rad(26), 0, 0),
				rightKnee = Vector3.new(math.rad(-28), 0, 0),
				leftKnee = Vector3.new(math.rad(-34), 0, 0),
			}, 18)
		end
	elseif repStyle == 2 then
		-- Style 2: Heavy Overhead Swings (arched windup -> explosive whip slam -> deep knee/waist squash landing!)
		local cycle = (trainState.workoutClock * 1.45) % 1
		if cycle < 0.40 then
			local u = cycle / 0.40
			local easeIn = u * u
			setFullBodyPose({
				waist = Vector3.new(math.rad(28 * easeIn), math.rad(-28 * easeIn), math.rad(-8 * easeIn)),
				neck = Vector3.new(math.rad(16 * easeIn), 0, 0),
				rightShoulder = Vector3.new(math.rad(42 + 136 * easeIn), math.rad(16 * easeIn), math.rad(-16)),
				leftShoulder = Vector3.new(math.rad(42 + 136 * easeIn), math.rad(-16 * easeIn), math.rad(16)),
				rightHip = Vector3.new(math.rad(14 * (1 - easeIn)), 0, 0),
				leftHip = Vector3.new(math.rad(14 * (1 - easeIn)), 0, 0),
				rightKnee = Vector3.new(math.rad(-18 * (1 - easeIn)), 0, 0),
				leftKnee = Vector3.new(math.rad(-18 * (1 - easeIn)), 0, 0),
			}, 26)
		elseif cycle < 0.72 then
			local d = math.clamp((cycle - 0.40) / 0.32, 0, 1)
			local whip = 1 - (1 - d) * (1 - d) * (1 - d)
			hopOffsetY = math.sin(d * math.pi) * 0.65
			setFullBodyPose({
				waist = Vector3.new(math.rad(28 - 72 * whip), math.rad(-28 + 64 * whip), math.rad(-8 + 18 * whip)),
				neck = Vector3.new(math.rad(16 - 28 * whip), 0, 0),
				rightShoulder = Vector3.new(math.rad(178 - 196 * whip), math.rad(16), math.rad(-16 - 20 * whip)),
				leftShoulder = Vector3.new(math.rad(178 - 196 * whip), math.rad(-16), math.rad(16 + 20 * whip)),
				rightHip = Vector3.new(math.rad(56 * whip), 0, 0),
				leftHip = Vector3.new(math.rad(56 * whip), 0, 0),
				rightKnee = Vector3.new(math.rad(-74 * whip), 0, 0),
				leftKnee = Vector3.new(math.rad(-74 * whip), 0, 0),
			}, 36)
		else
			local s = math.clamp((cycle - 0.72) / 0.28, 0, 1)
			local sq = math.sin(s * math.pi)
			hopOffsetY = -sq * 0.46
			setFullBodyPose({
				waist = Vector3.new(math.rad(-26 - 14 * sq), math.rad(18 * (1 - s)), 0),
				neck = Vector3.new(math.rad(14 * sq), 0, 0),
				rightShoulder = Vector3.new(math.rad(-18 + 46 * s), 0, math.rad(-32 * (1 - s * 0.5))),
				leftShoulder = Vector3.new(math.rad(-18 + 46 * s), 0, math.rad(32 * (1 - s * 0.5))),
				rightHip = Vector3.new(math.rad(52 + 26 * sq), 0, 0),
				leftHip = Vector3.new(math.rad(52 + 26 * sq), 0, 0),
				rightKnee = Vector3.new(math.rad(-68 - 32 * sq), 0, 0),
				leftKnee = Vector3.new(math.rad(-68 - 32 * sq), 0, 0),
			}, 28)
		end
	else
		-- Style 3: Explosive Squat-Jumps (deep coiled crouch -> explosive star-jump -> accented squash landing!)
		local cycle = (trainState.workoutClock * 1.35) % 1
		if cycle < 0.36 then
			local c = math.sin((cycle / 0.36) * math.pi * 0.5)
			hopOffsetY = -c * 0.45
			setFullBodyPose({
				waist = Vector3.new(math.rad(-36 * c), 0, 0),
				neck = Vector3.new(math.rad(22 * c), 0, 0),
				rightShoulder = Vector3.new(math.rad(-76 * c), 0, math.rad(-22 * c)),
				leftShoulder = Vector3.new(math.rad(-76 * c), 0, math.rad(22 * c)),
				rightHip = Vector3.new(math.rad(88 * c), 0, 0),
				leftHip = Vector3.new(math.rad(88 * c), 0, 0),
				rightKnee = Vector3.new(math.rad(-112 * c), 0, 0),
				leftKnee = Vector3.new(math.rad(-112 * c), 0, 0),
			}, 26)
		elseif cycle < 0.78 then
			local j = (cycle - 0.36) / 0.42
			hopOffsetY = math.sin(j * math.pi) * 2.85
			setFullBodyPose({
				waist = Vector3.new(math.rad(14), 0, 0),
				neck = Vector3.new(math.rad(14), 0, 0),
				rightShoulder = Vector3.new(math.rad(166), 0, math.rad(-52)),
				leftShoulder = Vector3.new(math.rad(166), 0, math.rad(52)),
				rightHip = Vector3.new(math.rad(78), 0, math.rad(-18)),
				leftHip = Vector3.new(math.rad(78), 0, math.rad(18)),
				rightKnee = Vector3.new(math.rad(-98), 0, 0),
				leftKnee = Vector3.new(math.rad(-98), 0, 0),
			}, 32)
		else
			local l = math.clamp((cycle - 0.78) / 0.22, 0, 1)
			local sq = math.sin(l * math.pi)
			hopOffsetY = -sq * 0.56
			setFullBodyPose({
				waist = Vector3.new(math.rad(-14 - 26 * sq), 0, 0),
				neck = Vector3.new(math.rad(18 * sq), 0, 0),
				rightShoulder = Vector3.new(math.rad(12 - 44 * sq), 0, math.rad(-28 - 20 * sq)),
				leftShoulder = Vector3.new(math.rad(12 - 44 * sq), 0, math.rad(28 + 20 * sq)),
				rightHip = Vector3.new(math.rad(36 + 52 * sq), 0, 0),
				leftHip = Vector3.new(math.rad(36 + 52 * sq), 0, 0),
				rightKnee = Vector3.new(math.rad(-48 - 64 * sq), 0, 0),
				leftKnee = Vector3.new(math.rad(-48 - 64 * sq), 0, 0),
			}, 30)
		end
	end

	local standPos = trainState.standPos + Vector3.new(0, hopOffsetY, 0)
	local lookFlat = Vector3.new(trainState.targetPos.X, standPos.Y, trainState.targetPos.Z)
	hrp.CFrame = CFrame.lookAt(standPos, lookFlat)

	ensureThirdPersonCamera(camera, hum, Vector3.new(1.8, 1.8, 0), dt)
end

local function triggerLuksongJump()
	if activeGame ~= "LuksongTinik" or luksongState.paused or luksongState.jumped or luksongState.takeoffSquashUntil > 0 then
		return
	end
	local geo = GameConfig.ZoneGeometry.LuksongTinik
	local dir = if geo.LaneEndX >= geo.LaneStartX then 1 else -1
	local distToBar = (geo.BarX - luksongState.x) * dir -- positive when approaching bar (takeoff line = BarX - 4)
	local reachMult = getLiveReachMultiplier(simState.gameStats, "LuksongTinik")
	-- Centered cleanly on the takeoff line (distToBar = 4 studs before BarX) with reach-scaled sweet spot & arc
	local accuracy = 1.0 - math.clamp(math.abs(distToBar - 4.5) / (9.5 * reachMult), 0, 0.35 / reachMult)
	local barHeight = geo.BaseBarHeight + (luksongState.round - 1) * geo.BarRisePerRound
	local clearanceBoost = 1 + (reachMult - 1) * 0.42
	local neededHeight = barHeight + 3.2 * reachMult
	local targetPeak = neededHeight * (0.95 + accuracy * 0.30) * clearanceBoost
	local gravity = 80 + math.min((luksongState.round - 1) * 14, 90)
	-- Snappy 0.055s spring-squash anticipation coil right before explosive takeoff!
	luksongState.pendingVy = math.sqrt(2 * gravity * targetPeak)
	luksongState.takeoffSquashUntil = os.clock() + 0.055
	spawnAirRing(
		Vector3.new(luksongState.x, GameConfig.Plaza.FloorTopY + 0.25, geo.LaneZ),
		GameConfig.Colors.Cream,
		3.6,
		1.2,
		0.12
	)
end

local function enterMinigame(id: MinigameId)
	if isExiting or activeGame then
		return
	end
	dismissOnboardingTutorial(localPlayer, hud)
	if not isGameUnlocked(id) then
		local defLocked = GameConfig.Minigames[id]
		hud:showToast("Unlock " .. defLocked.title .. " in GAMES first!", GameConfig.Colors.FiestaRed)
		return
	end
	leaveOpenRange()
	if trainState.inTraining then
		exitTraining()
	end
	local char, hum, hrp = getCharParts()
	if not hum or not hrp then
		return
	end

	-- Check BarangayWorld.WorldReady first so server build errors report clearly instead of faking loading
	local world = Workspace:FindFirstChild("BarangayWorld")
	if not world then
		warn("[FiestaController] Cannot start minigame: Workspace.BarangayWorld is missing!")
		hud:showToast("World failed to load! Check server output.", GameConfig.Colors.FiestaRed)
		return
	end
	local worldReady = world:GetAttribute("WorldReady")
	if worldReady == false then
		warn("[FiestaController] Cannot start minigame: BarangayWorld reported WorldReady = false (builder error).")
		hud:showToast("World build error! Check server output.", GameConfig.Colors.FiestaRed)
		return
	elseif worldReady ~= true then
		hud:showToast("Barangay world is still loading...", GameConfig.Colors.SunYellow)
		return
	end

	-- Verify physical 3D booth assets exist before starting (zero silent no-ops)
	local verifiedPaloPole: BasePart? = nil
	if id == "PaloSebo" then
		verifiedPaloPole = verifyPaloSeboBooth()
		if not verifiedPaloPole then
			hud:showToast("Palo Sebo booth missing! Check server output.", GameConfig.Colors.FiestaRed)
			return
		end
	elseif not verifyMinigameBooth(id) then
		hud:showToast("Minigame booth missing! Check server output.", GameConfig.Colors.FiestaRed)
		return
	end

	local def = GameConfig.Minigames[id]
	sessionToken += 1
	activeGame = id
	updateEquipBestVisibility(nil)
	fovPopOffset = 0
	clearClientVFX()
	hideActiveBoothBillboards(id)

	savedMovementState = {
		walkSpeed = hum.WalkSpeed,
		jumpPower = hum.JumpPower,
		jumpHeight = hum.JumpHeight,
		useJumpPower = hum.UseJumpPower,
		autoRotate = hum.AutoRotate,
		cameraOffset = hum.CameraOffset,
	}

	hum.PlatformStand = false
	hum.WalkSpeed = 0
	hum.JumpPower = 0
	hum.JumpHeight = 0
	hum.AutoRotate = true
	hrp.Anchored = true
	hrp.AssemblyLinearVelocity = Vector3.zero
	hrp.AssemblyAngularVelocity = Vector3.zero

	hud:enterMinigameUI(def)

	local camera = Workspace.CurrentCamera

	if id == "PaloSebo" then
		paloState.height = 0
		paloState.vel = 0
		paloState.wins = 0
		paloState.celebrating = false
		paloState.celebrateStart = 0
		paloState.lastSlideVfxAt = 0
		paloState.orbitActive = false
		paloState.climbPhase = 0
		paloState.climbTargetPhase = 0
		local pole = verifiedPaloPole
		local base = if pole
			then Vector3.new(pole.Position.X, pole.Position.Y - pole.Size.X * 0.5, pole.Position.Z)
			else GameConfig.ZoneGeometry.PaloSebo.PoleBasePos
		hrp.CFrame = CFrame.lookAt(base + Vector3.new(0, 3.2, 1.65), base + Vector3.new(0, 3.2, 0))
		frameInitialThirdPersonCamera(
			camera,
			hum,
			Vector3.new(2.2, 2.0, 0),
			CFrame.lookAt(base + Vector3.new(8, 8.5, 14), base + Vector3.new(0, 7, 0)),
			char
		)
	elseif id == "TumbangPreso" then
		tumbangState.stage = "Aim"
		tumbangState.clock = 0
		tumbangState.windupT = 0
		tumbangState.releaseClock = 0
		tumbangState.aim01 = 0.5
		tumbangState.manualAim = false
		tumbangState.power01 = 0.5
		tumbangState.streak = 0
		tumbangState.activeThrowLine = GameConfig.getUnlockedThrowLine(shopState.throwPower or 0)
		updateThrowLineVisuals()
		resetTinCanTransform()

		local geo = GameConfig.ZoneGeometry.TumbangPreso
		local lineX = tumbangState.activeThrowLine.throwLineX
		hrp.CFrame = CFrame.lookAt(Vector3.new(lineX - 2, 5, 0), geo.CanBasePos + Vector3.new(0, 3, 0))
		frameInitialThirdPersonCamera(
			camera,
			hum,
			Vector3.new(1.8, 1.8, 0),
			CFrame.lookAt(Vector3.new(lineX - 13, 10.5, 4.5), geo.CanBasePos + Vector3.new(-4, 3.2, 0))
		)

		local arrow = Instance.new("Part")
		arrow.Name = "AimArrow"
		arrow.Size = Vector3.new(0.8, 0.4, 5.5)
		arrow.Color = GameConfig.Colors.SunYellow
		arrow.Material = Enum.Material.Neon
		arrow.Anchored = true
		arrow.CanCollide = false
		arrow.Parent = vfxFolder
		tumbangState.arrow = arrow
	elseif id == "LuksongTinik" then
		luksongState.round = 1
		luksongState.x = GameConfig.ZoneGeometry.LuksongTinik.LaneStartX
		luksongState.y = 0
		luksongState.vy = 0
		luksongState.jumped = false
		luksongState.takeoffSquashUntil = 0
		luksongState.pendingVy = 0
		if luksongState.windTrailPart and luksongState.windTrailPart.Parent then
			luksongState.windTrailPart:Destroy()
		end
		luksongState.windTrailPart = nil
		luksongState.clearedThisRun = false
		luksongState.paused = false
		luksongState.clipped = false
		luksongState.knockVx = 0
		luksongState.spin = 0
		luksongState.sprintClock = 0
		luksongState.landedAt = 0
		luksongState.landedUntil = 0
		luksongState.meterPhase = 0
		luksongState.meterAlpha = 0
		updateLuksongBarHeight()
		local geo = GameConfig.ZoneGeometry.LuksongTinik
		hrp.CFrame = CFrame.lookAt(
			Vector3.new(luksongState.x, GameConfig.Plaza.FloorTopY + 3, geo.LaneZ),
			Vector3.new(geo.LaneEndX, GameConfig.Plaza.FloorTopY + 3, geo.LaneZ)
		)
		frameInitialThirdPersonCamera(
			camera,
			hum,
			Vector3.new(0, 2.2, 2.5),
			CFrame.lookAt(
				Vector3.new(geo.BarX, GameConfig.Plaza.FloorTopY + 8.5, geo.LaneZ + 18),
				Vector3.new(geo.BarX, GameConfig.Plaza.FloorTopY + 3.5, geo.LaneZ)
			),
			char
		)
		ContextActionService:UnbindAction(LUKSONG_CAS_ACTION)
		ContextActionService:BindActionAtPriority(
			LUKSONG_CAS_ACTION,
			function(_actionName: string, inputState: Enum.UserInputState, _inputObject: InputObject): Enum.ContextActionResult
				if inputState == Enum.UserInputState.Begin and activeGame == "LuksongTinik" then
					triggerLuksongJump()
					return Enum.ContextActionResult.Sink
				end
				return Enum.ContextActionResult.Pass
			end,
			false,
			Enum.ContextActionPriority.High.Value + 50,
			Enum.KeyCode.Space,
			Enum.KeyCode.E
		)
		local initBarHeight = geo.BaseBarHeight
		local lkReachMult = getLiveReachMultiplier(simState.gameStats, "LuksongTinik")
		local lkSweetHalf = math.clamp(0.11 * lkReachMult, 0.11, 0.20)
		hud:updateMinigameMeter({
			label = string.format("ROUND %d  •  TINIK %.1fm", luksongState.round, initBarHeight),
			value01 = 0,
			showNeedle = true,
			sweetSpotStart = math.clamp(0.40 - lkSweetHalf, 0.15, 0.35),
			sweetSpotEnd = math.clamp(0.40 + lkSweetHalf, 0.45, 0.65),
			scoreText = "Round: " .. tostring(luksongState.round),
			actionText = "JUMP! [SPACE / E]",
		})
		local hudAny = hud :: any
		if type(hudAny.setMeterPosition) == "function" then
			hudAny:setMeterPosition(0)
		end
	elseif id == "HampasPalayok" then
		palayokState.clock = 0
		palayokState.streak = 0
		palayokState.angle = 0
		palayokState.prevAngle = 0
		palayokState.aimAngle = 0
		palayokState.cooldown = 0
		palayokState.swingAnim = 0
		palayokState.smearSpawned = false
		palayokState.hitStopUntil = 0
		updatePalayokVisual(0, true)

		local geo = GameConfig.ZoneGeometry.HampasPalayok
		local archCF = getPalayokArchCF()
		local potCenter = archCF * Vector3.new(0, geo.ArchHeight - geo.RopeLength, 0)
		hrp.CFrame = CFrame.lookAt(geo.PlayerPos, Vector3.new(geo.ArchCenterPos.X, geo.PlayerPos.Y, geo.ArchCenterPos.Z))

		-- Hide local head/accessories/body cleanly in first-person mode
		setLocalFirstPersonHidden(char, true)
		palayokState.fpHiddenChar = char
		palayokState.fpActive = true

		-- Lock camera to crisp first-person eye level facing the swaying hanging Palayok
		local eyePos = geo.PlayerPos + Vector3.new(0, 1.85, 0)
		local fpCF = CFrame.lookAt(eyePos, potCenter - Vector3.new(0, 0.6, 0))
		if camera then
			camera.CameraType = Enum.CameraType.Scriptable
			camera.FieldOfView = DEFAULT_FOV
			camera.CFrame = fpCF
		end

		-- Attach visible 3D wooden pamalo bat viewmodel in lower-right camera foreground (scaled by reachMult)
		local batReachMult = getLiveReachMultiplier(simState.gameStats, "HampasPalayok")
		local batModel = buildFirstPersonBatViewmodel(vfxFolder, batReachMult)
		batModel:PivotTo(fpCF * CFrame.new(1.35, -0.95, -2.35) * CFrame.Angles(math.rad(-14), math.rad(16), math.rad(-12)))
		palayokState.batViewmodel = batModel
		palayokState.batReachMult = batReachMult
	end
end

-- ============================================================================
-- MINIGAME ACTION TRIGGER (SPACE / CHUNKY BUTTON)
-- ============================================================================
local function handleMinigameAction()
	if not activeGame then
		return
	end

	if activeGame == "PaloSebo" then
		if paloState.celebrating then
			return
		end
		local pole = getWorldBoothPart("PaloSebo", "BambooPole")
		if not pole then
			warn("[FiestaController] Palo Sebo BambooPole missing during climb; exiting cleanly.")
			exitMinigame()
			return
		end
		local paloReachMult = getLiveReachMultiplier(simState.gameStats, "PaloSebo")
		local climbMult = 1 + (paloReachMult - 1) * 0.55
		paloState.vel = math.min(paloState.vel + 12.5 * climbMult, 22 * climbMult)
		paloState.height += 2.25 * climbMult
		paloState.handToggle = not paloState.handToggle
		paloState.climbSway = if paloState.handToggle then 1 else -1
		paloState.climbTargetPhase += math.pi
		triggerFovPop(3.2)
		local poleBase = Vector3.new(pole.Position.X, pole.Position.Y - pole.Size.X * 0.5, pole.Position.Z)
		local sparkOrigin = poleBase + Vector3.new(0, 3.0 + paloState.height, 1.0)
		spawnPaloClimbFrictionVFX(sparkOrigin, false)
	elseif activeGame == "TumbangPreso" then
		if tumbangState.stage == "Aim" then
			tumbangState.stage = "Power"
			tumbangState.clock = 0
		elseif tumbangState.stage == "Power" then
			-- Stage 1: 0.2s backward arm windup + torso twist before releasing the tsinelas
			tumbangState.stage = "Windup"
			tumbangState.windupT = 0
			if tumbangState.arrow then
				tumbangState.arrow.Transparency = 1
			end
		end
	elseif activeGame == "LuksongTinik" then
		triggerLuksongJump()
	elseif activeGame == "HampasPalayok" then
		if palayokState.cooldown > 0 then
			return
		end
		palayokState.cooldown = 1.15
		palayokState.swingAnim = 1.0
		palayokState.smearSpawned = false
		triggerFovPop(4.5)

		local geo = GameConfig.ZoneGeometry.HampasPalayok
		local archCF = getPalayokArchCF()
		local potPos = archCF * Vector3.new(
			math.sin(palayokState.angle) * geo.RopeLength,
			geo.ArchHeight - math.cos(palayokState.angle) * geo.RopeLength,
			0
		)

		-- Exaggerated bamboo swing wind burst ahead of player
		local fwdToArch = (geo.ArchCenterPos - geo.PlayerPos)
		local swingBurstPos = geo.PlayerPos + Vector3.new(0, 2.0, 0) + fwdToArch.Unit * 3.4
		spawnBurst(swingBurstPos, 6, { GameConfig.Colors.Cream, GameConfig.Colors.SunYellow }, 14)

		-- Reach-scaled sweet spot with ~75ms local hit-stop + flying 3D terracotta shards + confetti
		local palayokReachMult = getLiveReachMultiplier(simState.gameStats, "HampasPalayok")
		local hitWindow = math.min(0.34 * palayokReachMult, 0.62)
		if math.abs(palayokState.angle - palayokState.aimAngle) <= hitWindow then
			palayokState.streak += 1
			palayokState.hitStopUntil = os.clock() + 0.075 -- Crisp ~75ms impact freeze right at smash contact
			triggerFovPop(9.5)
			updatePalayokVisual(palayokState.angle, false)
			local groundPos = Vector3.new(potPos.X, GameConfig.Plaza.FloorTopY + 0.4, potPos.Z)
			spawnAirRing(groundPos, GameConfig.Colors.SunYellow, 3.0 * palayokReachMult, 18.0 * palayokReachMult, 0.35)
			spawnAirRing(potPos, GameConfig.Colors.FiestaRed, 2.2 * palayokReachMult, 13.0 * palayokReachMult, 0.35)
			spawnPalayokShatterVFX(potPos, palayokReachMult)

			local reward = GameConfig.Minigames.HampasPalayok.baseReward + (palayokState.streak - 1) * 14
			awardPlayerBarya("HampasPalayok", reward, "SMASH! x" .. tostring(palayokState.streak), palayokState.streak, potPos)
		else
			palayokState.streak = 0
			hud:showToast("WHOOSH! AIM & SWING ON THE POT!", GameConfig.Colors.FiestaRed)
		end
	end
end

-- ============================================================================
-- PER-FRAME MINIGAME UPDATES
-- ============================================================================
local function stepPaloSebo(dt: number, char: Model?, hum: Humanoid, hrp: BasePart, camera: Camera?)
	if activeGame ~= "PaloSebo" then
		return
	end
	local pole = getWorldBoothPart("PaloSebo", "BambooPole")
	if not pole then
		warn("[FiestaController] Palo Sebo BambooPole missing in Workspace.BarangayWorld; exiting cleanly.")
		exitMinigame()
		return
	end

	local poleHeight = math.max(pole.Size.X, GameConfig.ZoneGeometry.PaloSebo.PoleHeight)
	local poleBase = Vector3.new(pole.Position.X, pole.Position.Y - pole.Size.X * 0.5, pole.Position.Z)
	local paloReachMult = getLiveReachMultiplier(simState.gameStats, "PaloSebo")
	local topHeight = getPaloSummitTargetHeight(poleHeight, paloReachMult)

	if not paloState.celebrating then
		local greaseSlide = 1.9 + (paloState.height / topHeight) * 2.8
		paloState.vel = math.max(paloState.vel - 20 * dt, -greaseSlide)
		paloState.height = math.clamp(paloState.height + paloState.vel * dt, 0, topHeight)

		-- Greased-pole friction sparks & sweat droplets while sliding down
		local nowPalo = os.clock()
		if paloState.vel < -0.6 and paloState.height > 0.6 and (nowPalo - paloState.lastSlideVfxAt) >= 0.14 then
			paloState.lastSlideVfxAt = nowPalo
			local slideOrigin = poleBase + Vector3.new(0, 3.1 + paloState.height, 0.95)
			spawnPaloClimbFrictionVFX(slideOrigin, true)
		end

		if paloState.height >= topHeight then
			paloState.celebrating = true
			paloState.celebrateStart = nowPalo
			paloState.orbitActive = true
			paloState.wins += 1
			paloState.summitFreezeUntil = nowPalo + 0.45 -- Snappy summit flag grab before dramatic two-arms-up cheer!
			triggerFovPop(10.0)
			local summitPos = poleBase + Vector3.new(0, math.min(poleHeight, topHeight + 2.0), 0)
			spawnAirRing(summitPos, GameConfig.Colors.SunYellow, 2.5, 18.0, 0.44)
			spawnAirRing(summitPos + Vector3.new(0, 0.4, 0), GameConfig.Colors.FiestaRed, 1.8, 12.5, 0.34)
			spawnPaloSummitConfetti(summitPos)
			local hudAny = hud :: any
			if type(hudAny.playConfettiBurst) == "function" then
				hudAny:playConfettiBurst(GameConfig.Colors.SunYellow, 28)
			end
			awardPlayerBarya("PaloSebo", GameConfig.Minigames.PaloSebo.baseReward + (paloState.wins - 1) * 10, "SUMMIT REACHED!", paloState.wins, summitPos)

			local token = sessionToken
			task.delay(1.4, function()
				if sessionToken ~= token or activeGame ~= "PaloSebo" then
					return
				end
				paloState.height = 0
				paloState.vel = 0
				paloState.celebrating = false
				paloState.orbitActive = false
				local camNow = Workspace.CurrentCamera
				if camNow then
					camNow.CameraType = Enum.CameraType.Custom
					camNow.CameraSubject = hum
				end
				triggerFovPop(-4.0)
			end)
		end
	end

	-- Exaggerated high-energy alternating arm-reach & knee-drive climbing cycle + side-to-side torso sway,
	-- or summit grab freeze -> dramatic two-arms-up victory cheer at the summit!
	local victoryBounce = 0
	if paloState.celebrating then
		if os.clock() < paloState.summitFreezeUntil then
			setFullBodyPose({
				waist = Vector3.new(math.rad(18), math.rad(-18), math.rad(-16)),
				neck = Vector3.new(math.rad(28), 0, 0),
				rightShoulder = Vector3.new(math.rad(178), 0, math.rad(-22)),
				leftShoulder = Vector3.new(math.rad(96), 0, math.rad(22)),
				rightHip = Vector3.new(math.rad(38), 0, 0),
				leftHip = Vector3.new(math.rad(68), 0, 0),
				rightKnee = Vector3.new(math.rad(-48), 0, 0),
				leftKnee = Vector3.new(math.rad(-88), 0, 0),
			}, 32)
		else
			local cheerClock = os.clock() * 15
			victoryBounce = math.abs(math.sin(cheerClock)) * 1.75
			local wave = math.sin(cheerClock)
			setFullBodyPose({
				waist = Vector3.new(math.rad(22), math.rad(wave * 16), math.rad(wave * 15)),
				neck = Vector3.new(math.rad(22), 0, math.rad(-wave * 8)),
				rightShoulder = Vector3.new(math.rad(176), 0, math.rad(-42 - wave * 26)),
				leftShoulder = Vector3.new(math.rad(176), 0, math.rad(42 + wave * 26)),
				rightHip = Vector3.new(math.rad(34 + math.max(0, wave) * 26), 0, math.rad(-16)),
				leftHip = Vector3.new(math.rad(34 + math.max(0, -wave) * 26), 0, math.rad(16)),
				rightKnee = Vector3.new(math.rad(-42 - math.max(0, wave) * 38), 0, 0),
				leftKnee = Vector3.new(math.rad(-42 - math.max(0, -wave) * 38), 0, 0),
			}, 30)
		end
	else
		paloState.climbSway *= math.max(0, 1 - dt * 6)
		paloState.climbPhase += (paloState.climbTargetPhase - paloState.climbPhase) * math.clamp(dt * 22, 0, 1)
		local cycle = math.sin(paloState.climbPhase + math.pi * 0.5) -- alternates cleanly between +1 (RightArm/LeftKnee) and -1 (LeftArm/RightKnee)
		local rightReach01 = 0.5 + 0.5 * cycle
		local leftReach01 = 1 - rightReach01
		setFullBodyPose({
			waist = Vector3.new(math.rad(-14), math.rad(cycle * 28), math.rad(cycle * 24)),
			neck = Vector3.new(math.rad(34), 0, math.rad(-cycle * 12)),
			rightShoulder = Vector3.new(math.rad(38 + 140 * rightReach01), 0, math.rad(-14 - 18 * rightReach01)),
			leftShoulder = Vector3.new(math.rad(38 + 140 * leftReach01), 0, math.rad(14 + 18 * leftReach01)),
			-- Exaggerated alternating knee-drive: RightArm high / LeftKnee driven up -> LeftArm high / RightKnee driven up!
			leftHip = Vector3.new(math.rad(-22 + 140 * rightReach01), 0, math.rad(16 * rightReach01)),
			leftKnee = Vector3.new(math.rad(-18 - 102 * rightReach01), 0, 0),
			rightHip = Vector3.new(math.rad(-22 + 140 * leftReach01), 0, math.rad(-16 * leftReach01)),
			rightKnee = Vector3.new(math.rad(-18 - 102 * leftReach01), 0, 0),
		}, 32)
	end

	local clampedClimbY = math.min(poleHeight - 1.5, 3.0 + paloState.height)
	local charPos = poleBase + Vector3.new(0, clampedClimbY + victoryBounce, 1.65)
	hrp.CFrame = CFrame.lookAt(charPos, poleBase + Vector3.new(0, clampedClimbY + victoryBounce, 0))

	local desiredOffset = Vector3.new(2.2, 2.0 + math.min(paloState.height * 0.04, 1.4), 0)
	if paloState.celebrating and paloState.orbitActive and camera then
		-- Celebratory smooth camera orbit around the summit prize hoop!
		if camera.CameraType ~= Enum.CameraType.Scriptable then
			camera.CameraType = Enum.CameraType.Scriptable
		end
		fovPopOffset += (0 - fovPopOffset) * math.clamp(dt * 8, 0, 1)
		local orbitElapsed = math.max(0, os.clock() - paloState.celebrateStart)
		local orbitAngle = 0.45 + orbitElapsed * 2.15
		local orbitRadius = 13.5
		local focusPos = poleBase + Vector3.new(0, clampedClimbY + 1.5, 0)
		local orbitPos = focusPos + Vector3.new(math.sin(orbitAngle) * orbitRadius, 3.2 + math.sin(orbitElapsed * 2.5) * 0.8, math.cos(orbitAngle) * orbitRadius)
		local safeOrbitCF = computeSafeCameraCFrame(focusPos, orbitPos, char)
		camera.CFrame = camera.CFrame:Lerp(safeOrbitCF, math.clamp(dt * 8, 0, 1))
		camera.FieldOfView += ((DEFAULT_FOV + fovPopOffset) - camera.FieldOfView) * math.clamp(dt * 12, 0, 1)
	else
		ensureThirdPersonCamera(camera, hum, desiredOffset, dt)
	end

	hud:updateMinigameMeter({
		label = string.format("POLE HEIGHT  •  %d STUD TIER", math.floor(topHeight + 0.5)),
		value01 = paloState.height / topHeight,
		showNeedle = false,
		scoreText = "Summits: " .. tostring(paloState.wins),
		actionText = if paloState.celebrating then "FIESTA WIN!" else "CLIMB! [SPACE]",
	})
end

local function stepTumbangPreso(dt: number, char: Model?, hum: Humanoid, hrp: BasePart, camera: Camera?)
	local geo = GameConfig.ZoneGeometry.TumbangPreso
	local lineX = tumbangState.activeThrowLine.throwLineX
	local distToCan = geo.CanBasePos.X - lineX
	tumbangState.clock += dt

	if tumbangState.canTumbling then
		local can = getWorldBoothPart("TumbangPreso", "TinCan")
		if can then
			tumbangState.canVel += Vector3.new(0, -45 * dt, 0)
			tumbangState.canPos += tumbangState.canVel * dt
			if tumbangState.canPos.Y < 3.0 then
				tumbangState.canPos = Vector3.new(tumbangState.canPos.X, 3.0, tumbangState.canPos.Z)
				tumbangState.canVel = Vector3.new(tumbangState.canVel.X * 0.7, math.abs(tumbangState.canVel.Y) * 0.35, tumbangState.canVel.Z * 0.7)
			end
			tumbangState.canRot += Vector3.new(9, 6, 11) * dt
			can.CFrame = CFrame.new(tumbangState.canPos) * CFrame.Angles(tumbangState.canRot.X, tumbangState.canRot.Y, tumbangState.canRot.Z)
		end
	end

	local shiftLocked = isShiftLockActive()
	local steer = getHorizontalSteerInput()
	local tumbangReachMult = getLiveReachMultiplier(simState.gameStats, "TumbangPreso")
	local lineBadge = string.format("%s (%.1fx)", tumbangState.activeThrowLine.name, tumbangState.activeThrowLine.multiplier)

	if tumbangState.stage == "Aim" then
		if shiftLocked and camera then
			local look = camera.CFrame.LookVector
			if look.X > 0.15 then
				local lateralZ = math.clamp((look.Z / look.X) * distToCan, -8, 8)
				tumbangState.aim01 = math.clamp(0.5 + lateralZ / 16, 0, 1)
			end
		elseif steer ~= 0 then
			tumbangState.manualAim = true
			tumbangState.aim01 = math.clamp(tumbangState.aim01 + steer * dt * 0.85, 0, 1)
		elseif not tumbangState.manualAim then
			tumbangState.aim01 = 0.5 + 0.5 * math.sin(tumbangState.clock * 2.8)
		end

		local lateralZ = (tumbangState.aim01 - 0.5) * 16
		local playerStandPos = Vector3.new(lineX - 2, 5, 0)
		local targetFlat = Vector3.new(geo.CanBasePos.X, 5, lateralZ)
		hrp.CFrame = hrp.CFrame:Lerp(CFrame.lookAt(playerStandPos, targetFlat), math.clamp(dt * 12, 0, 1))
		setFullBodyPose({
			waist = Vector3.new(math.rad(-10), math.rad(-12), 0),
			neck = Vector3.new(math.rad(4), math.rad(12), 0),
			rightShoulder = Vector3.new(math.rad(36), 0, math.rad(-14)),
			leftShoulder = Vector3.new(math.rad(28), 0, math.rad(18)),
			rightHip = Vector3.new(math.rad(16), 0, 0),
			leftHip = Vector3.new(math.rad(20), 0, 0),
			rightKnee = Vector3.new(math.rad(-22), 0, 0),
			leftKnee = Vector3.new(math.rad(-26), 0, 0),
		}, 16)

		if tumbangState.arrow then
			tumbangState.arrow.Transparency = 0
			local origin = Vector3.new(lineX + 2.5, 4.2, 0)
			local target = Vector3.new(geo.CanBasePos.X, 4.2, lateralZ)
			tumbangState.arrow.CFrame = CFrame.lookAt(origin, target)
		end
		local aimSweetHalf = math.clamp(0.22 * tumbangReachMult, 0.22, 0.42)
		hud:updateMinigameMeter({
			label = if shiftLocked then "SHIFT-LOCK • " .. lineBadge else lineBadge,
			value01 = tumbangState.aim01,
			showNeedle = true,
			sweetSpotStart = 0.5 - aimSweetHalf,
			sweetSpotEnd = 0.5 + aimSweetHalf,
			scoreText = "Streak: " .. tostring(tumbangState.streak),
			actionText = "LOCK AIM! [SPACE]",
		})
	elseif tumbangState.stage == "Power" then
		if shiftLocked and camera then
			local look = camera.CFrame.LookVector
			if look.X > 0.15 then
				local lateralZ = math.clamp((look.Z / look.X) * distToCan, -8, 8)
				tumbangState.aim01 = math.clamp(0.5 + lateralZ / 16, 0, 1)
			end
		elseif steer ~= 0 then
			tumbangState.aim01 = math.clamp(tumbangState.aim01 + steer * dt * 0.65, 0, 1)
		end

		local lateralZ = (tumbangState.aim01 - 0.5) * 16
		local playerStandPos = Vector3.new(lineX - 2, 5, 0)
		hrp.CFrame = hrp.CFrame:Lerp(
			CFrame.lookAt(playerStandPos, Vector3.new(geo.CanBasePos.X, 5, lateralZ)),
			math.clamp(dt * 12, 0, 1)
		)
		local pCoil = tumbangState.power01
		setFullBodyPose({
			waist = Vector3.new(math.rad(-6 + 12 * pCoil), math.rad(-18 - 18 * pCoil), math.rad(-6 * pCoil)),
			neck = Vector3.new(math.rad(4), math.rad(18 + 14 * pCoil), 0),
			rightShoulder = Vector3.new(math.rad(-22 - 48 * pCoil), 0, math.rad(-18 - 10 * pCoil)),
			leftShoulder = Vector3.new(math.rad(58 + 24 * pCoil), 0, math.rad(12)),
			leftHip = Vector3.new(math.rad(26 + 24 * pCoil), 0, 0),
			leftKnee = Vector3.new(math.rad(-34 - 28 * pCoil), 0, 0),
			rightHip = Vector3.new(math.rad(18), 0, 0),
			rightKnee = Vector3.new(math.rad(-24), 0, 0),
		}, 20)

		if tumbangState.arrow then
			tumbangState.arrow.Transparency = 0
			tumbangState.arrow.CFrame = CFrame.lookAt(
				Vector3.new(lineX + 2.5, 4.2, 0),
				Vector3.new(geo.CanBasePos.X, 4.2, lateralZ)
			)
		end

		tumbangState.power01 = 0.5 - 0.5 * math.cos(tumbangState.clock * 3.2)
		local pwrSweetHalf = math.clamp(0.27 * tumbangReachMult, 0.27, 0.42)
		hud:updateMinigameMeter({
			label = "THROW POWER • " .. lineBadge,
			value01 = tumbangState.power01,
			showNeedle = true,
			sweetSpotStart = math.clamp(0.55 - pwrSweetHalf, 0.08, 0.45),
			sweetSpotEnd = math.clamp(0.55 + pwrSweetHalf, 0.55, 0.96),
			scoreText = "Streak: " .. tostring(tumbangState.streak),
			actionText = "THROW TSINELAS! [SPACE]",
		})
	elseif tumbangState.stage == "Windup" then
		-- 0.20s deep pitcher windup (arm cocked far back behind head, left arm pointing forward, 45° twist, front leg lifted)
		tumbangState.windupT += dt
		local w = math.clamp(tumbangState.windupT / 0.2, 0, 1)
		setFullBodyPose(buildPitcherThrowPose(true, w), 28)
		if tumbangState.windupT >= 0.2 then
			tumbangState.stage = "Flying"
			tumbangState.flightT = 0
			tumbangState.releaseClock = 0
			triggerFovPop(5.5)

			local lateralZ = (tumbangState.aim01 - 0.5) * 12
			local distX = (distToCan - 7) + tumbangState.power01 * 14 -- Scales cleanly with unlocked throw line!
			tumbangState.startPos = Vector3.new(lineX, 5.2, 0)
			tumbangState.endPos = Vector3.new(lineX + distX, 2.5, lateralZ)

			local isGold = shopState.owned["GoldenTsinelas"] == true
			local slipScale = 1 + (tumbangReachMult - 1) * 0.35
			local slipper = Instance.new("Part")
			slipper.Name = "FlyingTsinelas"
			slipper.Size = Vector3.new(3.2 * slipScale, 0.6 * slipScale, 1.5 * slipScale)
			slipper.Color = if isGold then GameConfig.Colors.SunYellow else GameConfig.Colors.SkyBlue
			slipper.Material = Enum.Material.Neon
			slipper.Anchored = true
			slipper.CanCollide = false
			slipper.CFrame = CFrame.new(tumbangState.startPos)
			slipper.Parent = vfxFolder

			local att0 = Instance.new("Attachment")
			att0.Position = Vector3.new(0, 0.25, -0.65)
			att0.Parent = slipper
			local att1 = Instance.new("Attachment")
			att1.Position = Vector3.new(0, -0.25, 0.65)
			att1.Parent = slipper
			local trail = Instance.new("Trail")
			trail.Attachment0 = att0
			trail.Attachment1 = att1
			trail.Lifetime = 0.45
			trail.LightEmission = 1
			trail.Color = ColorSequence.new(
				if isGold then GameConfig.Colors.SunYellow else GameConfig.Colors.SkyBlue,
				GameConfig.Colors.White
			)
			trail.Transparency = NumberSequence.new(0.05, 1)
			trail.Parent = slipper

			tumbangState.slipper = slipper
		end
	elseif tumbangState.stage == "Flying" then
		tumbangState.flightT += dt * 1.9
		tumbangState.releaseClock += dt
		local t = math.clamp(tumbangState.flightT, 0, 1)
		-- Explosive 0.22s whip-forward follow-through + torso lean + jump-hop on release!
		local release01 = math.clamp(tumbangState.releaseClock / 0.22, 0, 1)
		setFullBodyPose(buildPitcherThrowPose(false, release01), 32)
		local hopY = if tumbangState.releaseClock <= 0.22 then math.sin(release01 * math.pi) * 1.45 else 0
		local lateralZ = (tumbangState.aim01 - 0.5) * 16
		local hopStandPos = Vector3.new(lineX - 2, 5 + hopY, 0)
		hrp.CFrame = CFrame.lookAt(hopStandPos, Vector3.new(geo.CanBasePos.X, 5 + hopY, lateralZ))
		local arcY = math.sin(t * math.pi) * 6.5
		local pos = tumbangState.startPos:Lerp(tumbangState.endPos, t) + Vector3.new(0, arcY, 0)
		if tumbangState.slipper then
			tumbangState.slipper.CFrame = CFrame.new(pos) * CFrame.Angles(0, tumbangState.flightT * 14, 0)
		end

		if tumbangState.flightT >= 1 then
			tumbangState.stage = "Resetting"
			local canCenter = geo.CanBasePos + Vector3.new(0, 1.5, 0)
			local dx = tumbangState.endPos.X - canCenter.X
			local dz = tumbangState.endPos.Z - canCenter.Z
			local hitDist = math.sqrt(dx * dx + dz * dz)

			local token = sessionToken
			local hitEnvelope = 7.2 * tumbangReachMult
			if hitDist <= hitEnvelope then
				tumbangState.streak += 1
				triggerFovPop(9.5)
				tumbangState.canTumbling = true
				tumbangState.canPos = canCenter
				tumbangState.canVel = Vector3.new(30, 24, (tumbangState.aim01 - 0.5) * 18)
				tumbangState.canRot = Vector3.zero
				-- Stage 2: radial impact burst first, then separated rising "+Php X" 0.16s later
				spawnAirRing(canCenter, GameConfig.Colors.SkyBlue, 2.2, 13.5, 0.42)
				local hitBurstCount = if tumbangState.streak >= 3 then 18 else 12
				spawnBurst(canCenter, hitBurstCount, { GameConfig.Colors.SunYellow, GameConfig.Colors.SkyBlue, GameConfig.Colors.White }, 24, 1.0, 1.3)

				local basePay = GameConfig.Minigames.TumbangPreso.baseReward + (tumbangState.streak - 1) * 8
				local multipliedPay = math.floor(basePay * tumbangState.activeThrowLine.multiplier + 0.5)
				local streakNow = tumbangState.streak
				task.delay(0.16, function()
					if sessionToken ~= token or activeGame ~= "TumbangPreso" then
						return
					end
					awardPlayerBarya("TumbangPreso", multipliedPay, "CAN HIT! x" .. tostring(streakNow), streakNow, canCenter)
				end)
			else
				tumbangState.streak = 0
				hud:showToast("MISSED THE CAN! TRY AGAIN!", GameConfig.Colors.FiestaRed)
			end

			task.delay(1.05, function()
				if sessionToken ~= token or activeGame ~= "TumbangPreso" then
					return
				end
				if tumbangState.slipper then
					tumbangState.slipper:Destroy()
					tumbangState.slipper = nil
				end
				resetTinCanTransform()
				tumbangState.stage = "Aim"
				tumbangState.manualAim = false
				tumbangState.clock = 0
			end)
		end
	end

	ensureThirdPersonCamera(camera, hum, Vector3.new(1.8, 1.8, 0), dt)
end

local function stepLuksongTinik(dt: number, char: Model?, hum: Humanoid, hrp: BasePart, camera: Camera?)
	if activeGame ~= "LuksongTinik" then
		return
	end
	local geo = GameConfig.ZoneGeometry.LuksongTinik
	local dir = if geo.LaneEndX >= geo.LaneStartX then 1 else -1
	local laneSpan = math.max(1, math.abs(geo.LaneEndX - geo.LaneStartX))
	local barHeight = geo.BaseBarHeight + (luksongState.round - 1) * geo.BarRisePerRound
	luksongState.sprintClock += dt
	luksongState.meterPhase += dt * 3.2

	if luksongState.clipped then
		-- Knockback bounce + comic spin in 3D when clipping the Tinik hurdle!
		luksongState.x += luksongState.knockVx * dt
		luksongState.knockVx *= math.max(0, 1 - dt * 3.2)
		luksongState.vy -= 56 * dt
		luksongState.y = math.max(0, luksongState.y + luksongState.vy * dt)
		luksongState.spin += dt * 11.5
	elseif not luksongState.paused then
		local runSpeed = 15.0 + math.min((luksongState.round - 1) * 0.9, 6.5)
		local gravity = 80 + math.min((luksongState.round - 1) * 14, 90)
		local prevX = luksongState.x
		local nowStep = os.clock()
		local inTakeoffSquash = (luksongState.takeoffSquashUntil > 0 and nowStep < luksongState.takeoffSquashUntil)
		if luksongState.takeoffSquashUntil > 0 and nowStep >= luksongState.takeoffSquashUntil then
			-- Release coiled spring-squash into explosive high tuck jump + wind streaks!
			luksongState.takeoffSquashUntil = 0
			luksongState.jumped = true
			luksongState.vy = luksongState.pendingVy
			luksongState.pendingVy = 0
			triggerFovPop(5.2)
			spawnAirRing(
				Vector3.new(luksongState.x, GameConfig.Plaza.FloorTopY + 1.2, geo.LaneZ),
				GameConfig.Colors.SunYellow,
				2.0,
				9.5,
				0.32
			)
			if luksongState.windTrailPart and luksongState.windTrailPart.Parent then
				luksongState.windTrailPart:Destroy()
			end
			luksongState.windTrailPart = createLuksongWindTrail(
				vfxFolder,
				Vector3.new(luksongState.x, GameConfig.Plaza.FloorTopY + 3.0, geo.LaneZ)
			)
		end
		luksongState.x += dir * runSpeed * (if inTakeoffSquash then 0.65 else 1.0) * dt

		if luksongState.jumped then
			local prevY = luksongState.y
			luksongState.vy -= gravity * dt
			luksongState.y += luksongState.vy * dt
			if luksongState.y <= 0 then
				luksongState.y = 0
				luksongState.vy = 0
				if prevY > 0.1 then
					local nowLand = os.clock()
					luksongState.landedAt = nowLand
					luksongState.landedUntil = nowLand + 0.62
					spawnLuksongLandingDust(Vector3.new(luksongState.x, GameConfig.Plaza.FloorTopY + 0.35, geo.LaneZ))
					if luksongState.windTrailPart then
						local oldTrail = luksongState.windTrailPart
						luksongState.windTrailPart = nil
						for _, child in ipairs(oldTrail:GetChildren()) do
							if child:IsA("Trail") or child:IsA("ParticleEmitter") then
								child.Enabled = false
							end
						end
						Debris:AddItem(oldTrail, 0.38)
					end
				end
			end
		end

		-- Check crossing the 3D Tinik hurdle at geo.BarX (reach-scaled forgiving clearance!)
		local crossedBar = (dir > 0 and prevX < geo.BarX and luksongState.x >= geo.BarX)
			or (dir < 0 and prevX > geo.BarX and luksongState.x <= geo.BarX)
		if crossedBar then
			local lkClearReach = getLiveReachMultiplier(simState.gameStats, "LuksongTinik")
			local clearMargin = 1.35 * (1 + (lkClearReach - 1) * 0.5)
			if luksongState.y >= barHeight - clearMargin then
				luksongState.clearedThisRun = true
				triggerFovPop(9.0)
				local bar = getWorldBoothPart("LuksongTinik", "JumpBar")
				if bar then
					bar.Color = GameConfig.Colors.SunYellow
				end
				for i = 1, 6 do
					local seg = getWorldBoothPart("LuksongTinik", "TinikSegment_" .. tostring(i))
					if seg and seg.Transparency < 0.5 then
						seg.Color = GameConfig.Colors.SunYellow
					end
				end
				local clearPos = Vector3.new(geo.BarX, GameConfig.Plaza.FloorTopY + barHeight, geo.LaneZ)
				spawnAirRing(clearPos, GameConfig.Colors.LeafGreen, 2.5, 14.0)
				spawnBurst(clearPos, 20, {
					GameConfig.Colors.LeafGreen,
					GameConfig.Colors.SunYellow,
					GameConfig.Colors.SkyBlue,
					GameConfig.Colors.FiestaRed,
				}, 22)
				local reward = GameConfig.Minigames.LuksongTinik.baseReward + luksongState.round * 15
				awardPlayerBarya("LuksongTinik", reward, "ROUND " .. tostring(luksongState.round) .. " CLEARED!", luksongState.round, clearPos)
			else
				luksongState.paused = true
				luksongState.clipped = true
				luksongState.takeoffSquashUntil = 0
				luksongState.pendingVy = 0
				if luksongState.windTrailPart and luksongState.windTrailPart.Parent then
					luksongState.windTrailPart:Destroy()
				end
				luksongState.windTrailPart = nil
				luksongState.knockVx = -dir * 24
				luksongState.vy = 18
				luksongState.spin = 0
				luksongState.round = 1
				triggerFovPop(-5.0)
				spawnBurst(Vector3.new(geo.BarX, GameConfig.Plaza.FloorTopY + barHeight * 0.6, geo.LaneZ), 10, {
					GameConfig.Colors.FiestaRed,
					GameConfig.Colors.SunYellow,
				}, 18)
				hud:showToast("BONK! CLIPPED THE TINIK!", GameConfig.Colors.FiestaRed)
				local token = sessionToken
				task.delay(1.05, function()
					if sessionToken ~= token or activeGame ~= "LuksongTinik" then
						return
					end
					luksongState.x = geo.LaneStartX
					luksongState.y = 0
					luksongState.vy = 0
					luksongState.jumped = false
					luksongState.clearedThisRun = false
					luksongState.paused = false
					luksongState.clipped = false
					luksongState.knockVx = 0
					luksongState.spin = 0
					updateLuksongBarHeight()
					triggerFovPop(-2.5)
				end)
			end
		end

		-- End of lane -> advance to next taller round!
		local reachedEnd = (dir > 0 and luksongState.x >= geo.LaneEndX) or (dir < 0 and luksongState.x <= geo.LaneEndX)
		if reachedEnd and not luksongState.paused then
			luksongState.paused = true
			if luksongState.clearedThisRun then
				luksongState.round += 1
			end
			local token = sessionToken
			task.delay(0.45, function()
				if sessionToken ~= token or activeGame ~= "LuksongTinik" then
					return
				end
				luksongState.x = geo.LaneStartX
				luksongState.y = 0
				luksongState.vy = 0
				luksongState.jumped = false
				luksongState.clearedThisRun = false
				luksongState.paused = false
				luksongState.clipped = false
				luksongState.knockVx = 0
				luksongState.spin = 0
				updateLuksongBarHeight()
				triggerFovPop(-2.5)
			end)
		end
	end

	-- 3D approach sprint, deep spring-loaded crouch, explosive high tuck jump, or heroic landing slam!
	local nowLk = os.clock()
	local isSpringSquash = (luksongState.takeoffSquashUntil > 0 and nowLk < luksongState.takeoffSquashUntil)
	local sprintBob = if (not luksongState.jumped and not luksongState.paused and not luksongState.clipped and not isSpringSquash)
		then math.abs(math.sin(luksongState.sprintClock * 14)) * 0.45
		else 0
	local squatOffsetY = 0
	local distToBarNow = (geo.BarX - luksongState.x) * dir
	if isSpringSquash then
		squatOffsetY = -0.95
	elseif not luksongState.clipped and not luksongState.jumped and distToBarNow > 0 and distToBarNow <= 9 then
		local crouchT = math.clamp(1 - ((distToBarNow - 3.5) / 5.5), 0.2, 1)
		squatOffsetY = -0.58 * crouchT
	elseif not luksongState.clipped and ((luksongState.jumped and luksongState.y <= 0.15) or nowLk < luksongState.landedUntil) then
		local landElapsed = math.max(0, nowLk - luksongState.landedAt)
		if landElapsed < 0.24 then
			squatOffsetY = -0.65 * math.sin((landElapsed / 0.24) * math.pi)
		end
	end
	local pos = Vector3.new(luksongState.x, GameConfig.Plaza.FloorTopY + 3.0 + luksongState.y + sprintBob + squatOffsetY, geo.LaneZ)
	if luksongState.windTrailPart and luksongState.windTrailPart.Parent and luksongState.jumped and not luksongState.clipped then
		luksongState.windTrailPart.CFrame = CFrame.new(pos)
	end
	local baseCF = CFrame.lookAt(pos, Vector3.new(geo.LaneEndX + dir * 10, pos.Y, geo.LaneZ))
	if luksongState.clipped then
		hrp.CFrame = baseCF * CFrame.Angles(math.rad(28), luksongState.spin, math.rad(16))
		local flail = math.sin(luksongState.spin * 2)
		setFullBodyPose({
			waist = Vector3.new(math.rad(20), math.rad(flail * 25), math.rad(flail * 22)),
			rightShoulder = Vector3.new(math.rad(145), 0, math.rad(-48)),
			leftShoulder = Vector3.new(math.rad(145), 0, math.rad(48)),
			rightHip = Vector3.new(math.rad(45 * flail), 0, 0),
			leftHip = Vector3.new(math.rad(-45 * flail), 0, 0),
			rightKnee = Vector3.new(math.rad(-65), 0, 0),
			leftKnee = Vector3.new(math.rad(-65), 0, 0),
		}, 26)
	elseif luksongState.jumped and luksongState.y > 0.15 then
		local airPitch = math.clamp(luksongState.vy * 0.018, -0.38, 0.42)
		hrp.CFrame = baseCF * CFrame.Angles(airPitch, 0, 0)
		-- Explosive high tuck jump: knees driven tight to chest, arms flung wide & skyward!
		local tuckFactor = math.clamp(1 - math.max(0, luksongState.vy - 18) / 28, 0.35, 1)
		setFullBodyPose({
			waist = Vector3.new(math.rad(-32 * tuckFactor + 12 * (1 - tuckFactor)), 0, 0),
			neck = Vector3.new(math.rad(22), 0, 0),
			rightShoulder = Vector3.new(math.rad(122), 0, math.rad(-76)),
			leftShoulder = Vector3.new(math.rad(122), 0, math.rad(76)),
			rightHip = Vector3.new(math.rad(124 * tuckFactor + 36 * (1 - tuckFactor)), 0, math.rad(-14)),
			leftHip = Vector3.new(math.rad(124 * tuckFactor + 36 * (1 - tuckFactor)), 0, math.rad(14)),
			rightKnee = Vector3.new(math.rad(-136 * tuckFactor - 38 * (1 - tuckFactor)), 0, 0),
			leftKnee = Vector3.new(math.rad(-136 * tuckFactor - 38 * (1 - tuckFactor)), 0, 0),
		}, 32)
	elseif (luksongState.jumped and luksongState.y <= 0.15) or nowLk < luksongState.landedUntil then
		hrp.CFrame = baseCF
		local landElapsed = math.max(0, nowLk - luksongState.landedAt)
		if landElapsed < 0.24 then
			-- Heroic landing slam with deep waist/knee squash absorption!
			local slam = math.sin((landElapsed / 0.24) * math.pi)
			setFullBodyPose({
				waist = Vector3.new(math.rad(-38 * slam - 12 * (1 - slam)), 0, 0),
				neck = Vector3.new(math.rad(24 * slam), 0, 0),
				rightShoulder = Vector3.new(math.rad(-36 * slam + 48 * (1 - slam)), 0, math.rad(-56 * slam - 28 * (1 - slam))),
				leftShoulder = Vector3.new(math.rad(-36 * slam + 48 * (1 - slam)), 0, math.rad(56 * slam + 28 * (1 - slam))),
				rightHip = Vector3.new(math.rad(96 * slam + 28 * (1 - slam)), 0, math.rad(-14)),
				leftHip = Vector3.new(math.rad(96 * slam + 28 * (1 - slam)), 0, math.rad(14)),
				rightKnee = Vector3.new(math.rad(-120 * slam - 34 * (1 - slam)), 0, 0),
				leftKnee = Vector3.new(math.rad(-120 * slam - 34 * (1 - slam)), 0, 0),
			}, 38)
		else
			-- Spring up into heroic triumphant landing pose!
			setFullBodyPose({
				waist = Vector3.new(math.rad(18), 0, 0),
				neck = Vector3.new(math.rad(14), 0, 0),
				rightShoulder = Vector3.new(math.rad(166), 0, math.rad(-38)),
				leftShoulder = Vector3.new(math.rad(166), 0, math.rad(38)),
				rightHip = Vector3.new(math.rad(24), 0, math.rad(-12)),
				leftHip = Vector3.new(math.rad(24), 0, math.rad(12)),
				rightKnee = Vector3.new(math.rad(-30), 0, 0),
				leftKnee = Vector3.new(math.rad(-30), 0, 0),
			}, 28)
		end
	else
		hrp.CFrame = baseCF * CFrame.Angles(if isSpringSquash then math.rad(-22) else math.rad(-12), 0, 0)
		-- Deep coiled spring-squash anticipation frame right before takeoff!
		if isSpringSquash then
			setFullBodyPose({
				waist = Vector3.new(math.rad(-48), 0, 0),
				neck = Vector3.new(math.rad(34), 0, 0),
				rightShoulder = Vector3.new(math.rad(-110), 0, math.rad(-32)),
				leftShoulder = Vector3.new(math.rad(-110), 0, math.rad(32)),
				rightHip = Vector3.new(math.rad(108), 0, 0),
				leftHip = Vector3.new(math.rad(108), 0, 0),
				rightKnee = Vector3.new(math.rad(-134), 0, 0),
				leftKnee = Vector3.new(math.rad(-134), 0, 0),
			}, 48)
		elseif distToBarNow > 0 and distToBarNow <= 9 then
			local crouchT = math.clamp(1 - ((distToBarNow - 3.5) / 5.5), 0.2, 1)
			setFullBodyPose({
				waist = Vector3.new(math.rad(-40 * crouchT), 0, 0),
				neck = Vector3.new(math.rad(28 * crouchT), 0, 0),
				rightShoulder = Vector3.new(math.rad(-92 * crouchT), 0, math.rad(-26 * crouchT)),
				leftShoulder = Vector3.new(math.rad(-92 * crouchT), 0, math.rad(26 * crouchT)),
				rightHip = Vector3.new(math.rad(92 * crouchT), 0, 0),
				leftHip = Vector3.new(math.rad(92 * crouchT), 0, 0),
				rightKnee = Vector3.new(math.rad(-118 * crouchT), 0, 0),
				leftKnee = Vector3.new(math.rad(-118 * crouchT), 0, 0),
			}, 32)
		else
			local stride = math.sin(luksongState.sprintClock * 17)
			setFullBodyPose({
				waist = Vector3.new(math.rad(-18), math.rad(stride * 14), 0),
				neck = Vector3.new(math.rad(12), 0, 0),
				rightShoulder = Vector3.new(math.rad(stride * 72), 0, math.rad(-14)),
				leftShoulder = Vector3.new(math.rad(-stride * 72), 0, math.rad(14)),
				rightHip = Vector3.new(math.rad(-stride * 58), 0, 0),
				leftHip = Vector3.new(math.rad(stride * 58), 0, 0),
				rightKnee = Vector3.new(math.rad(-36 - math.max(0, stride) * 48), 0, 0),
				leftKnee = Vector3.new(math.rad(-36 - math.max(0, -stride) * 48), 0, 0),
			}, 24)
		end
	end

	local desiredOffset = Vector3.new(0, 2.2 + barHeight * 0.25, 2.5)
	ensureThirdPersonCamera(camera, hum, desiredOffset, dt)

	local progress = math.clamp(math.abs(luksongState.x - geo.LaneStartX) / laneSpan, 0, 1)
	luksongState.meterAlpha = progress
	local lkReachMult = getLiveReachMultiplier(simState.gameStats, "LuksongTinik")
	local lkSweetHalf = math.clamp(0.11 * lkReachMult, 0.11, 0.20)
	hud:updateMinigameMeter({
		label = string.format("ROUND %d  •  TINIK %.1fm", luksongState.round, barHeight),
		value01 = luksongState.meterAlpha,
		showNeedle = true,
		sweetSpotStart = math.clamp(0.40 - lkSweetHalf, 0.15, 0.35),
		sweetSpotEnd = math.clamp(0.40 + lkSweetHalf, 0.45, 0.65),
		scoreText = "Round: " .. tostring(luksongState.round),
		actionText = if luksongState.clipped then "BONK!" elseif luksongState.jumped then "AIRBORNE!" else "JUMP! [SPACE / E]",
	})
	local hudAny = hud :: any
	if type(hudAny.setMeterPosition) == "function" then
		hudAny:setMeterPosition(luksongState.meterAlpha)
	end
end

local function stepHampasPalayok(dt: number, char: Model?, _hum: Humanoid, hrp: BasePart, camera: Camera?)
	local geo = GameConfig.ZoneGeometry.HampasPalayok
	local archCF = getPalayokArchCF()
	local eyePos = geo.PlayerPos + Vector3.new(0, 1.85, 0)

	if char and palayokState.fpHiddenChar ~= char then
		if palayokState.fpHiddenChar then
			setLocalFirstPersonHidden(palayokState.fpHiddenChar, false)
		end
		setLocalFirstPersonHidden(char, true)
		palayokState.fpHiddenChar = char
	end

	-- Keep FOV punch decaying smoothly in first-person mode
	fovPopOffset += (0 - fovPopOffset) * math.clamp(dt * 8, 0, 1)
	if math.abs(fovPopOffset) < 0.05 then
		fovPopOffset = 0
	end

	local now = os.clock()
	local inHitStop = now < palayokState.hitStopUntil
	if not inHitStop then
		palayokState.clock += dt
		if palayokState.cooldown > 0 then
			palayokState.cooldown = math.max(0, palayokState.cooldown - dt)
		end
		if palayokState.swingAnim > 0 then
			-- 0.36s cock-back windup -> dramatic cross-screen whip -> follow-through recovery
			palayokState.swingAnim = math.max(0, palayokState.swingAnim - dt / 0.36)
		end

		local swingSpeed = 2.4 + math.min(palayokState.streak * 0.35, 2.2)
		palayokState.prevAngle = palayokState.angle
		palayokState.angle = math.sin(palayokState.clock * swingSpeed) * 0.72
		local angularVel = (palayokState.angle - palayokState.prevAngle) / math.max(dt, 0.004)
		local potVisible = palayokState.cooldown <= 0.05
		updatePalayokVisual(palayokState.angle, potVisible, angularVel)

		local steer = getHorizontalSteerInput()
		if steer ~= 0 then
			palayokState.aimAngle = math.clamp(palayokState.aimAngle + steer * dt * 1.5, -0.68, 0.68)
		else
			palayokState.aimAngle *= math.max(0, 1 - dt * 5)
		end
	end

	local aimPotPos = archCF * Vector3.new(
		math.sin(palayokState.aimAngle) * geo.RopeLength,
		geo.ArchHeight - math.cos(palayokState.aimAngle) * geo.RopeLength - 0.6,
		0
	)
	hrp.CFrame = hrp.CFrame:Lerp(
		CFrame.lookAt(geo.PlayerPos, Vector3.new(aimPotPos.X, geo.PlayerPos.Y, aimPotPos.Z)),
		math.clamp(dt * 14, 0, 1)
	)

	-- Crisp first-person Scriptable camera at eye level facing the swaying hanging Palayok
	if camera then
		if camera.CameraType ~= Enum.CameraType.Scriptable then
			camera.CameraType = Enum.CameraType.Scriptable
		end
		local shakeCF = if inHitStop
			then CFrame.new(math.sin(now * 95) * 0.14, math.cos(now * 112) * 0.11, 0)
			else CFrame.identity
		local fpCF = CFrame.lookAt(eyePos, aimPotPos) * shakeCF
		camera.CFrame = fpCF
		local targetFov = DEFAULT_FOV + fovPopOffset
		camera.FieldOfView += (targetFov - camera.FieldOfView) * math.clamp(dt * 14, 0, 1)

		-- Animate visible 3D wooden pamalo bat viewmodel in lower-right foreground (scaled by reachMult)
		local batReachMult = getLiveReachMultiplier(simState.gameStats, "HampasPalayok")
		if not palayokState.batViewmodel or not palayokState.batViewmodel.Parent or math.abs((palayokState.batReachMult or 1.0) - batReachMult) > 0.02 then
			if palayokState.batViewmodel then
				palayokState.batViewmodel:Destroy()
			end
			palayokState.batViewmodel = buildFirstPersonBatViewmodel(vfxFolder, batReachMult)
			palayokState.batReachMult = batReachMult
		end
		local batModel = palayokState.batViewmodel
		if batModel then
			local baseOffset = CFrame.new(1.35, -0.95, -2.35)
			local batLocalCF: CFrame
			local isWhipPhase = false
			if palayokState.swingAnim > 0 or inHitStop then
				local s = if inHitStop then 0.56 else (1 - palayokState.swingAnim)
				if s < 0.24 then
					-- Cock back on windup
					local w = 1 - (1 - (s / 0.24)) * (1 - (s / 0.24))
					batLocalCF = CFrame.new(1.35 + 0.42 * w, -0.95 + 0.28 * w, -2.35 + 0.34 * w)
						* CFrame.Angles(math.rad(-14 - 38 * w), math.rad(16 - 28 * w), math.rad(-12 - 22 * w))
				elseif s < 0.64 then
					-- Whip dramatically across the screen with visible swing smear arc!
					isWhipPhase = true
					if not palayokState.smearSpawned and s >= 0.32 then
						palayokState.smearSpawned = true
						spawnBatSwingSmearArc(fpCF, batReachMult)
					end
					local p = (s - 0.24) / 0.40
					local whip = 1 - (1 - p) * (1 - p) * (1 - p)
					local arcDip = math.sin(p * math.pi) * 0.32
					batLocalCF = CFrame.new(
						1.77 - 3.12 * whip,
						-0.67 - arcDip - 0.18 * whip,
						-2.01 - 0.84 * math.sin(p * math.pi * 0.85)
					) * CFrame.Angles(
						math.rad(-52 + 118 * whip),
						math.rad(-12 + 128 * whip),
						math.rad(-34 + 132 * whip)
					)
				else
					-- Smooth follow-through recovery back to lower-right rest hold
					local r = (s - 0.64) / 0.36
					local easeR = r * r * (3 - 2 * r)
					batLocalCF = CFrame.new(
						-1.35 + 2.70 * easeR,
						-0.85 - 0.10 * easeR,
						-2.38 + 0.03 * easeR
					) * CFrame.Angles(
						math.rad(66 - 80 * easeR),
						math.rad(116 - 100 * easeR),
						math.rad(98 - 110 * easeR)
					)
				end
			else
				local bobX = math.sin(palayokState.clock * 3.6) * 0.04
				local bobY = math.cos(palayokState.clock * 7.2) * 0.03
				batLocalCF = baseOffset
					* CFrame.new(bobX, bobY, 0)
					* CFrame.Angles(math.rad(-14 + bobY * 35), math.rad(16), math.rad(-12 - bobX * 30))
			end
			batModel:PivotTo(fpCF * batLocalCF)
			local barrelPart = batModel:FindFirstChild("BatBarrel")
			if barrelPart then
				local smearTrail = barrelPart:FindFirstChild("BatSmearTrail")
				if smearTrail and smearTrail:IsA("Trail") then
					smearTrail.Enabled = isWhipPhase
				end
			end
		end
	end

	local needle01 = 0.5 + (palayokState.angle / 0.72) * 0.5
	local aimCenter01 = 0.5 + (palayokState.aimAngle / 0.72) * 0.5
	local palayokReachMult = getLiveReachMultiplier(simState.gameStats, "HampasPalayok")
	local palayokSweetHalf = math.clamp(0.22 * palayokReachMult, 0.22, 0.42)
	hud:updateMinigameMeter({
		label = "FIRST-PERSON BAT — SWING ON THE POT!",
		value01 = needle01,
		showNeedle = true,
		sweetSpotStart = math.clamp(aimCenter01 - palayokSweetHalf, 0, 0.56),
		sweetSpotEnd = math.clamp(aimCenter01 + palayokSweetHalf, 0.44, 1),
		scoreText = "Streak: " .. tostring(palayokState.streak),
		actionText = if palayokState.cooldown > 0 then "NEW POT..." else "SWING! [SPACE / CLICK / E]",
	})
end

-- ============================================================================
-- PLAZA PAD DETECTION
-- ============================================================================
local function checkPlazaPads()
	if activeGame or trainState.inTraining or isExiting then
		return
	end
	local _, _, hrp = getCharParts()
	if not hrp then
		return
	end

	local now = os.clock()
	local pos = hrp.Position

	-- Check Training Corner Pad & Personal PlotTrainer Pad (auto-enters practice training mode on step!)
	if now >= trainState.cooldownUntil then
		local trainPadPart = getWorldBoothPart("TrainingCorner", "EntryPad")
		local trainPos = if trainPadPart then trainPadPart.Position else GameConfig.ZoneGeometry.TrainingCorner.PadPos
		local tdx = pos.X - trainPos.X
		local tdz = pos.Z - trainPos.Z
		if (tdx * tdx + tdz * tdz) <= 92 and math.abs(pos.Y - trainPos.Y) < 8 then
			enterTraining(nil)
			return
		end

		local ownLotId = getClaimedLotId()
		if ownLotId then
			local lotDef = GameConfig.getResidentialLot(ownLotId)
			local world = Workspace:FindFirstChild("BarangayWorld")
			local lotsRoot = if world then world:FindFirstChild("ResidentialLots") else nil
			local myLot = if lotsRoot then lotsRoot:FindFirstChild("Lot_" .. tostring(ownLotId)) else nil
			local lotTrainPad = if myLot then myLot:FindFirstChild("LotTrainPad", true) else nil
			local trainerModel = if myLot
				then (
					myLot:FindFirstChild("LotDummyBench")
					or myLot:FindFirstChild("PlotTrainer")
					or myLot:FindFirstChild("PlotTrainer_" .. tostring(ownLotId))
				)
				else nil
			local trainerPad = if lotTrainPad and lotTrainPad:IsA("BasePart")
				then lotTrainPad
				elseif trainerModel
				then (
					trainerModel:FindFirstChild("LotTrainPad")
					or trainerModel:FindFirstChild("TrainerPad")
					or trainerModel:FindFirstChild("EntryPad")
				)
				else nil
			local trainerPos: Vector3? = if trainerPad and trainerPad:IsA("BasePart")
				then trainerPad.Position
				elseif lotDef then lotDef.trainerPos
				else nil
			if trainerPos then
				local ptdx = pos.X - trainerPos.X
				local ptdz = pos.Z - trainerPos.Z
				if (ptdx * ptdx + ptdz * ptdz) <= 64 and math.abs(pos.Y - trainerPos.Y) < 8 then
					enterTraining(ownLotId)
					return
				end
			end
		end
	end

	-- Track Sari-Sari Store close transition -> enforce leave-zone (>11 studs) + 2.5s reopen cooldown
	local shopOpenNow = hud:isShopOpen()
	if simState.wasShopOpen and not shopOpenNow then
		markShopClosed()
	end
	simState.wasShopOpen = shopOpenNow

	-- Check Sari-Sari Store Pad (generous ~9.5-stud horizontal radius; requires leaving >11 studs + cooldown after close)
	local shopPadPart = getWorldBoothPart("SariSariStore", "ShopPad")
	local shopPos = if shopPadPart then shopPadPart.Position else GameConfig.Plaza.ShopPadPos
	local sdx = pos.X - shopPos.X
	local sdz = pos.Z - shopPos.Z
	local shopDistSq = sdx * sdx + sdz * sdz
	if shopDistSq > (11 * 11) then
		simState.shopPadRequireExit = false
	elseif shopDistSq <= 92 and math.abs(pos.Y - shopPos.Y) < 8 then
		if not shopOpenNow and not simState.shopPadRequireExit and now >= simState.shopReopenCooldownUntil then
			simState.shopReopenCooldownUntil = now + 2.5
			hud:setShopOpen(true)
			simState.wasShopOpen = true
		end
	end

	-- Check Player's Own Residential Bahay Lot Pads (UpgradePad, DummyUpgradePad, PenSlotsPad, unlocked LotPedestal_1..8)
	nearbyLotUpgrade = false
	simState.nearbyDummyUpgrade = false
	simState.nearbyPenSlots = false
	local foundLotPedestal: number? = nil
	local claimedLotId: number? = if typeof(shopState.lotId) == "number"
		then shopState.lotId
		else (if typeof(localPlayer:GetAttribute("ClaimedLot")) == "number"
			then (localPlayer:GetAttribute("ClaimedLot") :: number)
			else nil)
	if claimedLotId then
		local world = Workspace:FindFirstChild("BarangayWorld")
		local lotsRoot = if world then world:FindFirstChild("ResidentialLots") else nil
		local myLot = if lotsRoot then lotsRoot:FindFirstChild("Lot_" .. tostring(claimedLotId)) else nil
		if myLot then
			local dummyPad = myLot:FindFirstChild("DummyUpgradePad", true)
			if dummyPad and dummyPad:IsA("BasePart") then
				local ddx = pos.X - dummyPad.Position.X
				local ddz = pos.Z - dummyPad.Position.Z
				if (ddx * ddx + ddz * ddz) <= 58 and math.abs(pos.Y - dummyPad.Position.Y) < 8 then
					simState.nearbyDummyUpgrade = true
				end
			end
			local slotsPad = myLot:FindFirstChild("PenSlotsPad", true)
			if slotsPad and slotsPad:IsA("BasePart") then
				local sldx = pos.X - slotsPad.Position.X
				local sldz = pos.Z - slotsPad.Position.Z
				if (sldx * sldx + sldz * sldz) <= 58 and math.abs(pos.Y - slotsPad.Position.Y) < 8 then
					simState.nearbyPenSlots = true
				end
			end
			local upPad = myLot:FindFirstChild("UpgradePad")
			if upPad and upPad:IsA("BasePart") then
				local udx = pos.X - upPad.Position.X
				local udz = pos.Z - upPad.Position.Z
				if (udx * udx + udz * udz) <= 58 and math.abs(pos.Y - upPad.Position.Y) < 8 then
					nearbyLotUpgrade = true
				end
			end
			if shopState.equippedTrophy then
				local bestLotPedDistSq = 48
				for slotIdx = 1, 8 do
					local ped = myLot:FindFirstChild("LotPedestal_" .. tostring(slotIdx))
					if ped and ped:GetAttribute("Unlocked") == true then
						local pedBase = ped:FindFirstChild("PedestalBase")
						if pedBase and pedBase:IsA("BasePart") then
							local ldx = pos.X - pedBase.Position.X
							local ldz = pos.Z - pedBase.Position.Z
							local lDistSq = ldx * ldx + ldz * ldz
							if lDistSq <= bestLotPedDistSq and math.abs(pos.Y - pedBase.Position.Y) < 8 then
								bestLotPedDistSq = lDistSq
								foundLotPedestal = slotIdx
							end
						end
					end
				end
			end
		end
	end
	nearbyLotPedestalSlot = foundLotPedestal

	-- Check Showcase Trophy Pedestals (when carrying an equipped trophy)
	local foundPedestal: number? = nil
	if shopState.equippedTrophy then
		local world = Workspace:FindFirstChild("BarangayWorld")
		local showcase = if world then world:FindFirstChild("FiestaShowcase") else nil
		if showcase then
			local bestPedDistSq = 82
			for i = 1, GameConfig.ZoneGeometry.GachaStation.PedestalCount do
				local pedModel = showcase:FindFirstChild("Pedestal_" .. tostring(i))
				local pedBase = if pedModel then pedModel:FindFirstChild("PedestalBase") else nil
				if pedBase and pedBase:IsA("BasePart") then
					local pdx = pos.X - pedBase.Position.X
					local pdz = pos.Z - pedBase.Position.Z
					local pDistSq = pdx * pdx + pdz * pdz
					if pDistSq <= bestPedDistSq and math.abs(pos.Y - pedBase.Position.Y) < 8 then
						bestPedDistSq = pDistSq
						foundPedestal = i
					end
				end
			end
		end
	end
	nearbyPedestalIndex = foundPedestal

	-- Check Central Gacha Palayok Station Pad
	local gachaPadPart = getWorldBoothPart("GachaStation", "EntryPad")
	local gachaPos = if gachaPadPart then gachaPadPart.Position else GameConfig.ZoneGeometry.GachaStation.PadPos
	local gdx = pos.X - gachaPos.X
	local gdz = pos.Z - gachaPos.Z
	nearbyGacha = ((gdx * gdx + gdz * gdz) <= 115) and (math.abs(pos.Y - gachaPos.Y) < 8)

	-- Check 4 Minigame Entry Pads (generous ~10-13 stud walk-on radius; NO auto-start)
	local closestNearby: MinigameId? = nil
	local closestDistSq = 180
	for _, id in ipairs(GameConfig.MinigameOrder) do
		local cooldownUntil = exitCooldownUntil[id] or 0
		if now >= cooldownUntil then
			local def = GameConfig.Minigames[id]
			local padPart = getWorldBoothPart(id, "EntryPad")
			local padPos = if padPart then padPart.Position else def.entryPadPos
			local dx = pos.X - padPos.X
			local dz = pos.Z - padPos.Z
			local distSq = dx * dx + dz * dz

			if distSq <= closestDistSq and math.abs(pos.Y - padPos.Y) < 8 then
				closestDistSq = distSq
				closestNearby = id
			end
		end
	end

	nearbyGame = closestNearby
	if foundLotPedestal and shopState.equippedTrophy and now >= padLockUntil then
		hud:setPlazaPrompt(nil, "PLACE FOLKLORE IN YARD #" .. tostring(foundLotPedestal) .. "! [E]")
	elseif simState.nearbyDummyUpgrade and now >= padLockUntil then
		hud:setPlazaPrompt(nil, "UPGRADE TRAINING DUMMY! [E]")
	elseif simState.nearbyPenSlots and now >= padLockUntil then
		hud:setPlazaPrompt(nil, "UPGRADE PEN SLOTS! [E]")
	elseif nearbyLotUpgrade and now >= padLockUntil then
		local curStage = shopState.houseStage or 1
		local nextStage = GameConfig.getBahayStage(curStage + 1)
		if nextStage then
			hud:setPlazaPrompt(nil, string.format("UPGRADE BAHAY (%s)! [E]", formatPhp(nextStage.cost)))
		else
			hud:setPlazaPrompt(nil, "MAX STAGE: FIESTA MANSION!")
		end
	elseif foundPedestal and shopState.equippedTrophy and now >= padLockUntil then
		hud:setPlazaPrompt(nil, "PLACE FOLKLORE ON PEDESTAL #" .. tostring(foundPedestal) .. "! [E]")
	elseif nearbyGacha and now >= padLockUntil then
		hud:setPlazaPrompt(nil, "SMASH GACHA PALAYOK! [E]")
	elseif closestNearby and now >= padLockUntil then
		local def = GameConfig.Minigames[closestNearby]
		hud:setPlazaPrompt(nil, "PLAY " .. def.title .. "! [E]")
	else
		hud:setPlazaPrompt(nil, nil)
	end
	updateEquipBestVisibility(pos)
end

-- ============================================================================
-- WIRING: REMOTES, HUD, INPUT, RENDER LOOP
-- ============================================================================
remotes.SyncData.OnClientEvent:Connect(function(data: unknown)
	if typeof(data) ~= "table" then
		return
	end
	local payload = data :: {
		barya: number?,
		throwPower: number?,
		owned: { [string]: boolean }?,
		equipped: { [string]: boolean }?,
		trophies: { [string]: FiestaHUD.TrophyOwnedState }?,
		equippedTrophy: string?,
		lotId: number?,
		houseStage: number?,
		lotStoredPhp: number?,
		lotPhpPerMin: number?,
		lotPhpPerSec: number?,
		ownedGear: { [string]: boolean }?,
		equippedGearId: string?,
		dummyStage: number?,
		penSlotTier: number?,
		maxPenSlots: number?,
		unlockedTrails: { [string]: boolean }?,
		equippedTrailId: string?,
		trophyInstances: { any }?,
		discoveredTrophies: { [string]: boolean }?,
		unlockAlerts: { any }?,
		unlockedGames: { [string]: boolean }?,
		gameStats: { [string]: any }?,
		displayedTrophies: { any }?,
	}
	if typeof(payload.barya) == "number" then
		shopState.barya = payload.barya
	end
	local rangeNeedsRefresh = false
	if typeof(payload.throwPower) == "number" then
		shopState.throwPower = payload.throwPower
		updateThrowLineVisuals()
		if trainState.inTraining then
			hud:updateTrainingUI(payload.throwPower)
		end
		rangeNeedsRefresh = true
	end
	if typeof(payload.owned) == "table" then
		shopState.owned = payload.owned
	end
	if typeof(payload.equipped) == "table" then
		shopState.equipped = payload.equipped
	end
	if typeof(payload.trophies) == "table" then
		shopState.trophies = payload.trophies
	end
	if typeof(payload.lotId) == "number" then
		shopState.lotId = payload.lotId
	end
	if typeof(payload.houseStage) == "number" then
		if shopState.houseStage ~= payload.houseStage then
			rangeNeedsRefresh = true
		end
		shopState.houseStage = payload.houseStage
	end
	if typeof(payload.lotStoredPhp) == "number" then
		shopState.lotStoredPhp = payload.lotStoredPhp
	end
	if typeof(payload.lotPhpPerMin) == "number" then
		shopState.lotPhpPerMin = payload.lotPhpPerMin
	end
	if typeof(payload.lotPhpPerSec) == "number" then
		simState.lotPhpPerSec = payload.lotPhpPerSec
	end
	if typeof(payload.ownedGear) == "table" then
		simState.ownedGear = payload.ownedGear
	end
	if typeof(payload.equippedGearId) == "string" and payload.equippedGearId ~= "" then
		if simState.equippedGearId ~= payload.equippedGearId then
			simState.equippedGearId = payload.equippedGearId
			rangeNeedsRefresh = true
			if simState.hotbarSlot == 1 or rangeState.inOpenRange then
				attachHeldGearModel(localPlayer.Character, simState.equippedGearId)
			end
		end
	end
	if typeof(payload.dummyStage) == "number" then
		simState.dummyStage = payload.dummyStage
	end
	if typeof(payload.penSlotTier) == "number" then
		simState.penSlotTier = payload.penSlotTier
	end
	if typeof(payload.maxPenSlots) == "number" then
		simState.maxPenSlots = payload.maxPenSlots
	end
	if typeof(payload.unlockedTrails) == "table" then
		simState.unlockedTrails = payload.unlockedTrails
	end
	simState.equippedTrailId = if typeof(payload.equippedTrailId) == "string" and payload.equippedTrailId ~= ""
		then payload.equippedTrailId
		else ""
	if typeof(payload.trophyInstances) == "table" then
		simState.trophyInstances = payload.trophyInstances
	end
	if typeof(payload.discoveredTrophies) == "table" then
		simState.discoveredTrophies = payload.discoveredTrophies
	end
	if typeof(payload.unlockAlerts) == "table" then
		simState.unlockAlerts = payload.unlockAlerts
	end
	if typeof(payload.unlockedGames) == "table" then
		unlockedGames = payload.unlockedGames
		simState.unlockedGames = unlockedGames
	end
	if typeof(payload.gameStats) == "table" then
		gameStats = payload.gameStats
		simState.gameStats = gameStats
	end
	if typeof(payload.displayedTrophies) == "table" then
		displayedTrophies = payload.displayedTrophies
	end
	if rangeNeedsRefresh then
		local maxRangeStuds = getCurrentMaxRangeStuds()
		if trainState.inTraining then
			local nextBiomeName, nextBiomeRange = getNextBiomeSafe(maxRangeStuds)
			local hudAny = hud :: any
			if type(hudAny.setTrainingOverlay) == "function" then
				hudAny:setTrainingOverlay(true, maxRangeStuds, nextBiomeName, nextBiomeRange)
			end
		end
		if rangeState.inOpenRange then
			updateRangeMaxBar(nil)
			rangeState.lastHudDist = math.floor(maxRangeStuds + 0.5)
			local biomeName = if rangeState.lastHudZone ~= "" then rangeState.lastHudZone else "Barangay Yard"
			local hudAny = hud :: any
			if type(hudAny.setRangeOverlay) == "function" then
				hudAny:setRangeOverlay(true, biomeName, rangeState.zoomAlpha)
			end
			if type(hudAny.setRangeHUD) == "function" then
				hudAny:setRangeHUD(true, maxRangeStuds, biomeName)
			end
		end
	end
	local prevTrophy = shopState.equippedTrophy
	if typeof(payload.equippedTrophy) == "string" and payload.equippedTrophy ~= "" then
		shopState.equippedTrophy = payload.equippedTrophy
	else
		shopState.equippedTrophy = nil
	end
	if prevTrophy ~= nil and shopState.equippedTrophy == nil then
		resetCharacterPose(localPlayer.Character)
	end
	pushHudState()
	updateEquipBestVisibility(nil)
end)

remotes.UnlockGame.OnClientEvent:Connect(function(data: unknown)
	if typeof(data) ~= "table" then
		return
	end
	local res = data :: {
		ok: boolean?,
		gameId: string?,
		message: string?,
	}
	if res.ok then
		if typeof(res.gameId) == "string" and res.gameId ~= "" then
			unlockedGames[res.gameId] = true
			simState.unlockedGames[res.gameId] = true
			pushHudState()
		end
		hud:pulsePhpCounter()
		hud:showToast(
			if typeof(res.message) == "string" and res.message ~= "" then res.message else "Game Unlocked!",
			GameConfig.Colors.LeafGreen
		)
	elseif typeof(res.message) == "string" and res.message ~= "" then
		hud:showToast(res.message, GameConfig.Colors.FiestaRed)
	end
end)

remotes.EquipBestTrophies.OnClientEvent:Connect(function(data: unknown)
	if typeof(data) ~= "table" then
		return
	end
	local res = data :: {
		ok: boolean?,
		placedCount: number?,
		maxSlots: number?,
		lotPhpPerSec: number?,
		lotPhpPerMin: number?,
	}
	local placed = res.placedCount or 0
	local maxSlots = res.maxSlots or 2
	local ratePerSec = if typeof(res.lotPhpPerSec) == "number"
		then res.lotPhpPerSec
		elseif typeof(res.lotPhpPerMin) == "number" then (res.lotPhpPerMin / 60)
		else simState.lotPhpPerSec
	if res.ok and placed > 0 then
		hud:pulsePhpCounter()
		hud:showToast(
			string.format("Equipped Best Folklore (%d/%d) · +%s!", placed, maxSlots, formatPhpPerSec(ratePerSec)),
			GameConfig.Colors.LeafGreen
		)
	else
		hud:showToast("No Folklore to equip yet! Shoot targets or smash a Gacha Palayok!", GameConfig.Colors.SunYellow)
	end
end)

remotes.OpenPalayok.OnClientEvent:Connect(function(data: unknown)
	if typeof(data) ~= "table" then
		return
	end
	local res = data :: {
		ok: boolean?,
		message: string?,
		trophyId: string?,
		trophyName: string?,
		rarity: string?,
		variantId: string?,
		variantLabel: string?,
		variantMultiplier: number?,
		phpPerMin: number?,
		isDuplicate: boolean?,
		newLevel: number?,
		bonusPhp: number?,
	}
	if not res.ok then
		if typeof(res.message) == "string" then
			hud:showToast(res.message, GameConfig.Colors.FiestaRed)
		end
		return
	end

	hud:pulsePhpCounter()

	local revealPayload: FiestaHUD.GachaRevealPayload = {
		trophyId = (res.trophyId or "BambooSipa") :: TrophyId,
		trophyName = res.trophyName or "Fiesta Folklore",
		rarity = res.rarity or "Common",
		variantId = res.variantId or "Normal",
		variantLabel = res.variantLabel or "NORMAL",
		variantMultiplier = res.variantMultiplier or 1.0,
		phpPerMin = res.phpPerMin or 2,
		isDuplicate = res.isDuplicate == true,
		newLevel = res.newLevel or 1,
		bonusPhp = res.bonusPhp or 0,
	}
	playGachaPalayokSpectacle(localPlayer, hud, revealPayload)
end)

remotes.MythicAnnouncement.OnClientEvent:Connect(function(data: unknown)
	if typeof(data) ~= "table" then
		return
	end
	local msg = data :: {
		playerName: string?,
		trophyName: string?,
		rarity: string?,
		variantLabel: string?,
	}
	local pName = msg.playerName or "A Player"
	local tName = msg.trophyName or "Fiesta Folklore"
	local rarity = msg.rarity or "Mythic"
	local variantTag = if msg.variantLabel and msg.variantLabel ~= "" and msg.variantLabel ~= "NORMAL"
		then (msg.variantLabel .. " ")
		else ""
	local rarityDef = (GameConfig.Rarities :: { [string]: { color: Color3 } })[rarity]
	local accent = if rarityDef then rarityDef.color else GameConfig.Colors.SunYellow
	hud:showServerBanner(
		string.format("%s revealed a %s%s %s!", pName, variantTag, rarity, tName),
		accent
	)
end)

remotes.UpgradeBahay.OnClientEvent:Connect(function(data: unknown)
	if typeof(data) ~= "table" then
		return
	end
	local res = data :: {
		ok: boolean?,
		message: string?,
		stage: number?,
		stageName: string?,
		lotId: number?,
	}
	if not res.ok then
		if typeof(res.message) == "string" then
			hud:showToast(res.message, GameConfig.Colors.FiestaRed)
		end
		return
	end
	local lotDef = if typeof(res.lotId) == "number" then GameConfig.getResidentialLot(res.lotId) else nil
	local origin = if lotDef then (lotDef.originPos + Vector3.new(0, 7, 0)) else Vector3.new(0, 8, 0)
	spawnBurst(origin, 22, {
		GameConfig.Colors.SunYellow,
		GameConfig.Colors.LeafGreen,
		GameConfig.Colors.SkyBlue,
		GameConfig.Colors.FiestaRed,
	}, 28, 1.0, 1.4)
	spawnAirRing(origin, GameConfig.Colors.LeafGreen, 4, 24, 0.5)
	fovPopOffset = 8.5
	hud:pulsePhpCounter()
	local stageName = res.stageName or "NEW BAHAY"
	local stageDef = if typeof(res.stage) == "number" then GameConfig.getBahayStage(res.stage) else nil
	local perkSuffix = if stageDef and stageDef.perkLabel ~= "" then (" · " .. stageDef.perkLabel) else ""
	hud:showToast("UPGRADED TO " .. string.upper(stageName) .. "!" .. perkSuffix, GameConfig.Colors.LeafGreen)
end)

if remotes.CollectLotIncome then
	remotes.CollectLotIncome.OnClientEvent:Connect(function(data: unknown)
		if typeof(data) ~= "table" then
			return
		end
		local res = data :: {
			ok: boolean?,
			amount: number?,
			lotId: number?,
		}
		local amount = res.amount or 0
		if not res.ok or amount <= 0 then
			return
		end
		local _, _, hrp = getCharParts()
		local startOrigin = if hrp then (hrp.Position + Vector3.new(0, 1.5, 0)) else Vector3.new(0, 4, 0)
		spawnFloatingTextCue(startOrigin, "+" .. formatPhp(amount), GameConfig.Colors.LeafGreen)
		hud:pulsePhpCounter()
	end)
end

remotes.RangeHit.OnClientEvent:Connect(function(data: unknown)
	if typeof(data) ~= "table" then
		return
	end
	local res = data :: {
		ok: boolean?,
		outOfRange: boolean?,
		reward: number?,
		amount: number?,
		php: number?,
		phpPerSec: number?,
		hitPos: Vector3?,
		targetPos: Vector3?,
		zoneName: string?,
		biomeName: string?,
		message: string?,
		sizeTier: string?,
		sizeLabel: string?,
		oddsText: string?,
		trophyId: string?,
		trophyName: string?,
		rarity: string?,
		diceResults: { any }?,
		totalLuck: number?,
	}
	local _, _, hrp = getCharParts()
	local fxPos = if typeof(res.hitPos) == "Vector3"
		then res.hitPos
		elseif typeof(res.targetPos) == "Vector3" then res.targetPos
		elseif rangeState.lastImpactPos then rangeState.lastImpactPos
		elseif hrp then (hrp.Position + hrp.CFrame.LookVector * 24)
		else Vector3.new(0, GameConfig.OpenRange.BaseY + 3, GameConfig.OpenRange.FiringLineZ - 25)

	if res.outOfRange then
		spawnBurst(
			fxPos,
			12,
			{
				GameConfig.Colors.FiestaRed,
				Color3.fromRGB(251, 146, 60),
				GameConfig.Colors.SunYellow,
			},
			20,
			0.85,
			0.95
		)
		spawnAirRing(fxPos, GameConfig.Colors.FiestaRed, 1.8, 9.0, 0.32)
		spawnFloatingTextCue(fxPos, "OUT OF RANGE! TRAIN MORE POWER", GameConfig.Colors.FiestaRed)
		hud:showToast(
			if typeof(res.message) == "string" and res.message ~= ""
				then res.message
				else "OUT OF RANGE! Train more Throw Power!",
			GameConfig.Colors.FiestaRed
		)
		return
	end

	if res.ok then
		rangeState.hitStopUntil = os.clock() + 0.045
		triggerFovPop(5.5)

		-- 1. Glowing projectile streak + 0.35s bullet-time camera follow downrange to the impact spot!
		local gearDef = getGearDefSafe(simState.equippedGearId)
		local streakColor: Color3 = if gearDef and typeof(gearDef.accentColor) == "Color3"
			then gearDef.accentColor
			else GameConfig.Colors.SunYellow
		local launchStart = if hrp
			then (hrp.Position + hrp.CFrame.RightVector * 1.1 + Vector3.new(0, 1.4, 0))
			else (fxPos + Vector3.new(0, 4, 24))
		local bulletTimeDur = BULLET_TIME_DURATION_SEC
		spawnProjectileStreak(launchStart, fxPos, streakColor, bulletTimeDur)

		rangeState.camSequenceToken += 1
		local seqToken = rangeState.camSequenceToken
		if rangeState.inOpenRange or rangeState.camActive then
			local nowSeq = os.clock()
			rangeState.camSequenceMode = "bulletTime"
			rangeState.camSeqStart = nowSeq
			rangeState.camSeqDuration = bulletTimeDur
			rangeState.camSeqStartPos = launchStart
			rangeState.camSeqEndPos = fxPos
			rangeState.camSeqArcHeight = math.clamp((fxPos - launchStart).Magnitude * 0.06, 1.4, 8.5)
			rangeState.camSeqSizeTier = if typeof(res.sizeTier) == "string" then res.sizeTier else "Normal"
			rangeState.camSeqFocusStart = nowSeq + bulletTimeDur
			rangeState.camSeqFocusUntil = nowSeq + 3.6
		end

		-- 2. Radial impact shockwave + spark burst, then drop the 3D Clay Palayok climax!
		local sizeDef = getSizeTierSafe(res.sizeTier)
		local accentColor: Color3 = if typeof(sizeDef.color) == "Color3" then sizeDef.color else GameConfig.Colors.SunYellow
		task.delay(bulletTimeDur - 0.03, function()
			if rangeState.camSequenceToken == seqToken then
				spawnRangeTargetHitReaction(fxPos, nil, accentColor)
				spawnImpactPalayokEscalation(
					fxPos,
					res.sizeTier,
					accentColor,
					function(stepIdx: number, _tierId: string, isShatter: boolean)
						if rangeState.camSequenceToken ~= seqToken then
							return
						end
						if isShatter then
							rangeState.hitStopUntil = os.clock() + 0.06
							local burstPunch = if stepIdx >= 6 then -7.0 elseif stepIdx >= 5 then -5.8 else -4.5
							rangeState.palayokFovPunch = burstPunch
							rangeState.palayokShakeAmp = if stepIdx >= 7
								then 1.55
								elseif stepIdx >= 6 then 1.20
								elseif stepIdx >= 5 then 0.85
								else 0.55
							triggerFovPop(if stepIdx >= 6 then 6.5 else 4.5)
						else
							local tierFovPunches = { -3.0, -3.5, -4.0, -4.6, -5.4, -6.2, -7.0 }
							local tierShakes = { 0.16, 0.22, 0.30, 0.40, 0.68, 0.96, 1.32 }
							local punch = tierFovPunches[stepIdx] or -3.5
							rangeState.palayokFovPunch = punch
							rangeState.palayokShakeAmp = math.max(rangeState.palayokShakeAmp, tierShakes[stepIdx] or 0.25)
							triggerFovPop(punch)
						end
					end
				)
			end
		end)

		local reward = res.reward or res.amount or res.php or 0
		if typeof(res.phpPerSec) == "number" and res.phpPerSec > 0 then
			spawnFloatingTextCue(fxPos, "+" .. formatPhpPerSec(res.phpPerSec), GameConfig.Colors.LeafGreen)
		elseif reward > 0 then
			spawnFloatingPhpCue(fxPos, reward, GameConfig.Colors.SunYellow)
		end
		local hudAny = hud :: any
		if type(hudAny.pulseCashPill) == "function" then
			hudAny:pulseCashPill(if reward > 0 then reward else nil)
		else
			hud:pulsePhpCounter()
		end
		if type(hudAny.playConfettiBurst) == "function" and (res.sizeTier == "Huge" or res.sizeTier == "Massive" or res.sizeTier == "Gigantic" or res.sizeTier == "Colossal") then
			hudAny:playConfettiBurst(accentColor, 26)
		end

		-- 3. Invoke 4-Beat Hatch Reveal (starburst -> Luck Dice -> Palayok escalation -> +Php X/s + CLICK TO CONTINUE)
		if type(hudAny.playHatchReveal) == "function" and typeof(res.trophyId) == "string" and res.trophyId ~= "" then
			rangeState.hatchRevealActive = true
			rangeState.fireHeld = false
			hudAny:playHatchReveal(res, function()
				rangeState.hatchRevealActive = false
				if rangeState.camSequenceToken == seqToken then
					rangeState.camSequenceMode = "none"
					rangeState.camSeqFocusUntil = 0
				end
			end)
		elseif typeof(res.message) == "string" and res.message ~= "" then
			hud:showToast(res.message, GameConfig.Colors.LeafGreen)
		elseif typeof(res.trophyName) == "string" and res.trophyName ~= "" then
			hud:showToast(
				string.format(
					"Caught %s (%s) · +%s!",
					res.trophyName,
					res.sizeLabel or res.sizeTier or "NORMAL",
					formatPhpPerSec(res.phpPerSec or 0)
				),
				GameConfig.Colors.LeafGreen
			)
		end
	end
end)

hud:onActionPressed(handleMinigameAction)
hud:onExitPressed(exitMinigame)
hud:onLeaveTrainingPressed(exitTraining)
hud:onTrainingBonusClicked(function()
	if trainState.inTraining then
		trainState.bonusVisible = false
		launchTrainingThrow(true)
	end
end)
hud:onPlazaPressed(function()
	dismissOnboardingTutorial(localPlayer, hud)
	leaveOpenRange()
	if trainState.inTraining then
		exitTraining()
	end
	if activeGame then
		exitMinigame()
	end
	resetCharacterPose(localPlayer.Character)
	local _, hum, hrp = getCharParts()
	if hrp then
		local entrancePos = GameConfig.Environment.CourtEntrancePos
		local lookAtPos = GameConfig.Environment.CourtEntranceLookAt
		local targetFlat = Vector3.new(lookAtPos.X, entrancePos.Y, lookAtPos.Z)
		local entranceCF = CFrame.lookAt(entrancePos, targetFlat)
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
		hrp.CFrame = entranceCF
		local camera = Workspace.CurrentCamera
		if camera and hum then
			local forward = entranceCF.LookVector
			local camPos = entrancePos - forward * 14 + Vector3.new(0, 5.5, 0)
			frameInitialThirdPersonCamera(
				camera,
				hum,
				Vector3.zero,
				CFrame.lookAt(camPos, targetFlat + Vector3.new(0, 1.5, 0))
			)
		end
	end
end)

hud:onHomePressed(function()
	dismissOnboardingTutorial(localPlayer, hud)
	leaveOpenRange()
	if trainState.inTraining then
		exitTraining()
	end
	if activeGame then
		exitMinigame()
	end
	resetCharacterPose(localPlayer.Character)
	local claimedLotId = getClaimedLotId()
	local lotDef = if claimedLotId then GameConfig.getResidentialLot(claimedLotId) else nil
	if not lotDef then
		hud:showToast("No Bahay lot claimed yet!", GameConfig.Colors.SunYellow)
		return
	end
	local _, hum, hrp = getCharParts()
	if hrp then
		local homeCF = lotDef.homeReturnCFrame
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
		hrp.CFrame = homeCF
		local camera = Workspace.CurrentCamera
		if camera and hum then
			local pos = homeCF.Position
			local forward = homeCF.LookVector
			local camPos = pos - forward * 14 + Vector3.new(0, 5.5, 0)
			frameInitialThirdPersonCamera(
				camera,
				hum,
				Vector3.zero,
				CFrame.lookAt(camPos, pos + forward * 12 + Vector3.new(0, 1.5, 0))
			)
		end
		hud:showToast("Returned to " .. lotDef.label .. "!", GameConfig.Colors.LeafGreen)
	end
end)
local function triggerNearbyPlazaAction()
	if activeGame or trainState.inTraining then
		return
	end
	if nearbyLotPedestalSlot and shopState.equippedTrophy then
		local slot = nearbyLotPedestalSlot
		remotes.PlaceLotTrophy:FireServer(slot, shopState.equippedTrophy)
		hud:showToast("Placed Folklore in Yard #" .. tostring(slot) .. "!", GameConfig.Colors.LeafGreen)
	elseif simState.nearbyDummyUpgrade and remotes.UpgradeDummy then
		remotes.UpgradeDummy:FireServer()
	elseif simState.nearbyPenSlots and remotes.UpgradePenSlots then
		remotes.UpgradePenSlots:FireServer()
	elseif nearbyLotUpgrade then
		remotes.UpgradeBahay:FireServer()
	elseif nearbyPedestalIndex and shopState.equippedTrophy then
		local idx = nearbyPedestalIndex
		remotes.PlaceTrophy:FireServer(idx, shopState.equippedTrophy)
		hud:showToast("Placed Folklore on Pedestal #" .. tostring(idx) .. "!", GameConfig.Colors.LeafGreen)
	elseif nearbyGacha then
		dismissOnboardingTutorial(localPlayer, hud)
		hud:setGachaOpen(true)
	elseif nearbyGame then
		enterMinigame(nearbyGame)
	end
end

hud:onQuickPlayPressed(triggerNearbyPlazaAction)

hud:onGachaCrateClicked(function(crateId: GachaCrateId)
	remotes.OpenPalayok:FireServer(crateId)
end)

hud:onTrophyCarryClicked(function(trophyId: TrophyId)
	remotes.EquipTrophy:FireServer(trophyId)
	local def = GameConfig.getTrophy(trophyId)
	if shopState.equippedTrophy == trophyId then
		hud:showToast("Stowed " .. (if def then def.name else trophyId), GameConfig.Colors.SkyBlue)
	else
		hud:showToast("Carrying " .. (if def then def.name else trophyId) .. "!", GameConfig.Colors.SunYellow)
	end
end)

hud:onTrophyPlaceClicked(function(trophyId: TrophyId)
	if nearbyLotPedestalSlot then
		remotes.PlaceLotTrophy:FireServer(nearbyLotPedestalSlot, trophyId)
		local def = GameConfig.getTrophy(trophyId)
		hud:showToast(
			string.format("Placed %s in Yard #%d!", if def then def.name else trophyId, nearbyLotPedestalSlot),
			GameConfig.Colors.LeafGreen
		)
		return
	end
	local count = GameConfig.ZoneGeometry.GachaStation.PedestalCount
	local targetIdx = nearbyPedestalIndex
	if not targetIdx then
		pedestalCursor = (pedestalCursor % count) + 1
		targetIdx = pedestalCursor
	end
	remotes.PlaceTrophy:FireServer(targetIdx, trophyId)
	local def = GameConfig.getTrophy(trophyId)
	hud:showToast(
		string.format("Placed %s on Pedestal #%d!", if def then def.name else trophyId, targetIdx),
		GameConfig.Colors.LeafGreen
	)
end)

hud:onShopItemClicked(function(itemId: ShopItemId)
	local result = remotes.BuyItem:InvokeServer(itemId)
	if typeof(result) == "table" then
		local res = result :: {
			ok: boolean?,
			message: string?,
			barya: number?,
			owned: { [string]: boolean }?,
			equipped: { [string]: boolean }?,
		}
		if typeof(res.barya) == "number" then
			shopState.barya = res.barya
		end
		if typeof(res.owned) == "table" then
			shopState.owned = res.owned
		end
		if typeof(res.equipped) == "table" then
			shopState.equipped = res.equipped
		end
		pushHudState()
		if typeof(res.message) == "string" then
			hud:showToast(
				res.message,
				if res.ok then GameConfig.Colors.LeafGreen else GameConfig.Colors.FiestaRed
			)
		end
	end
end)

local function selectHotbarSlot(slot: number)
	if activeGame or trainState.inTraining or isExiting then
		return
	end
	local char = localPlayer.Character
	local hudAny = hud :: any

	if slot == 1 then
		if simState.hotbarSlot == 1 and not rangeState.inOpenRange then
			simState.hotbarSlot = 0
			attachHeldGearModel(char, nil)
		else
			simState.hotbarSlot = 1
			if shopState.equippedTrophy then
				remotes.EquipTrophy:FireServer(shopState.equippedTrophy)
			end
			attachHeldGearModel(char, simState.equippedGearId)
		end
		if type(hudAny.setHotbarSelection) == "function" then
			hudAny:setHotbarSelection(simState.hotbarSlot)
		end
		return
	end

	-- Slots 2..5: toggle holding a caught trophy in-hand (sorted descending by phpPerSec to match FiestaHUD hotbar)
	local unequipped: { any } = {}
	local allInstances: { any } = {}
	for _, inst in ipairs(simState.trophyInstances) do
		if typeof(inst) == "table" then
			table.insert(allInstances, inst)
			if inst.equippedSlot == nil then
				table.insert(unequipped, inst)
			end
		end
	end
	local pool = if #unequipped > 0 then unequipped else allInstances
	table.sort(pool, function(a: any, b: any): boolean
		return (tonumber(a.phpPerSec) or 0) > (tonumber(b.phpPerSec) or 0)
	end)
	local targetInst = pool[slot - 1]
	if targetInst and typeof(targetInst) == "table" then
		attachHeldGearModel(char, nil)
		if simState.hotbarSlot == slot then
			simState.hotbarSlot = 0
			if shopState.equippedTrophy then
				remotes.EquipTrophy:FireServer(shopState.equippedTrophy)
			end
		else
			simState.hotbarSlot = slot
			if typeof(targetInst.trophyId) == "string" then
				remotes.EquipTrophy:FireServer(targetInst.trophyId)
			elseif typeof(targetInst.uid) == "string" and remotes.PickUpTrophy then
				remotes.PickUpTrophy:FireServer(targetInst.uid)
			end
		end
		if type(hudAny.setHotbarSelection) == "function" then
			hudAny:setHotbarSelection(simState.hotbarSlot)
		end
	else
		simState.hotbarSlot = 0
		attachHeldGearModel(char, nil)
		if type(hudAny.setHotbarSelection) == "function" then
			hudAny:setHotbarSelection(0)
		end
	end
end

UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
	if gameProcessed then
		return
	end

	if trainState.inTraining then
		if input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.Backspace or input.KeyCode == Enum.KeyCode.E then
			exitTraining()
		elseif input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.Space then
			-- Click/tap x2 bonus during training bench loop
			if trainState.throwAnim <= 0.45 then
				trainState.bonusVisible = false
				hud:setTrainingBonusVisible(false)
				launchTrainingThrow(true)
			end
		end
	elseif activeGame then
		if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.Return then
			handleMinigameAction()
		elseif activeGame == "HampasPalayok"
			and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.E)
		then
			if input.UserInputType ~= Enum.UserInputType.MouseButton1 or not isPointerOverHud(getPointerGuiPos(input.Position)) then
				handleMinigameAction()
			end
		elseif input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.Backspace then
			exitMinigame()
		end
	else
		if rangeState.inOpenRange
			and not isAnyModalOpen()
			and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.Space)
		then
			if input.UserInputType == Enum.UserInputType.MouseButton1
				and not isShiftLockActive()
				and isPointerOverHud(getPointerGuiPos(input.Position))
			then
				return
			end
			rangeState.fireHeld = true
			triggerOpenRangeThrow()
		elseif rangeState.inOpenRange and (input.KeyCode == Enum.KeyCode.E or input.KeyCode == Enum.KeyCode.Escape) then
			leaveOpenRange(true)
		elseif input.KeyCode == Enum.KeyCode.One then
			selectHotbarSlot(1)
		elseif input.KeyCode == Enum.KeyCode.Two then
			selectHotbarSlot(2)
		elseif input.KeyCode == Enum.KeyCode.Three then
			selectHotbarSlot(3)
		elseif input.KeyCode == Enum.KeyCode.Four then
			selectHotbarSlot(4)
		elseif input.KeyCode == Enum.KeyCode.Five then
			selectHotbarSlot(5)
		elseif input.KeyCode == Enum.KeyCode.E then
			triggerNearbyPlazaAction()
		elseif input.KeyCode == Enum.KeyCode.G then
			hud:setGamesOpen(not hud:isGamesOpen())
		elseif input.KeyCode == Enum.KeyCode.B then
			local willOpen = not hud:isShopOpen()
			hud:setShopOpen(willOpen)
			simState.wasShopOpen = willOpen
			if not willOpen then
				markShopClosed()
			end
		end
	end
end)

UserInputService.InputEnded:Connect(function(input: InputObject)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.Space then
		rangeState.fireHeld = false
	end
end)

UserInputService.InputChanged:Connect(function(input: InputObject, gameProcessed: boolean)
	if gameProcessed or not rangeState.inOpenRange or activeGame or trainState.inTraining or isAnyModalOpen() then
		return
	end
	if not isShiftLockActive() and isPointerOverHud(getPointerGuiPos(input.Position)) then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseWheel then
		rangeState.zoomTarget = math.clamp(rangeState.zoomTarget - input.Position.Z * 3.5, RANGE_ZOOM_MIN, RANGE_ZOOM_MAX)
	elseif input.UserInputType == Enum.UserInputType.MouseMovement then
		rangeState.usingTouchAim = false
		if isShiftLockActive() then
			local cam = Workspace.CurrentCamera
			local fovScale = if cam then (cam.FieldOfView / DEFAULT_FOV) else 1
			local sens = 0.0024 * fovScale
			rangeState.aimYawTarget = math.clamp(rangeState.aimYawTarget - input.Delta.X * sens, -0.58, 0.58)
			rangeState.aimPitchTarget = math.clamp(rangeState.aimPitchTarget - input.Delta.Y * sens, -0.38, 0.18)
		end
	elseif input.UserInputType == Enum.UserInputType.Touch then
		rangeState.usingTouchAim = true
		local cam = Workspace.CurrentCamera
		local fovScale = if cam then (cam.FieldOfView / DEFAULT_FOV) else 1
		local sens = 0.0032 * fovScale
		rangeState.aimYawTarget = math.clamp(rangeState.aimYawTarget - input.Delta.X * sens, -0.58, 0.58)
		rangeState.aimPitchTarget = math.clamp(rangeState.aimPitchTarget - input.Delta.Y * sens, -0.38, 0.18)
	end
end)

UserInputService.TouchPinch:Connect(function(
	_touchPositions: { Vector2 },
	scale: number,
	_velocity: number,
	state: Enum.UserInputState,
	gameProcessed: boolean
)
	if gameProcessed or not rangeState.inOpenRange or activeGame or trainState.inTraining or isAnyModalOpen() then
		return
	end
	if state == Enum.UserInputState.Begin then
		rangeState.pinchStartZoom = rangeState.zoomTarget
	elseif state == Enum.UserInputState.Change and scale > 0.05 then
		rangeState.zoomTarget = math.clamp(rangeState.pinchStartZoom / scale, RANGE_ZOOM_MIN, RANGE_ZOOM_MAX)
	end
end)

FiestaHUD.setEquipBestHandler(function()
	remotes.EquipBestTrophies:FireServer()
end)
updateEquipBestVisibility(nil)

	local function alignSpawnCameraToBoulevard(char: Model)
		if activeGame or trainState.inTraining then
			return
		end
		local hrpInst = char:WaitForChild("HumanoidRootPart", 5)
		local hum = char:WaitForChild("Humanoid", 5)
		if not hrpInst or not hrpInst:IsA("BasePart") or not hum or not hum:IsA("Humanoid") then
			return
		end
		-- Wait two frames after character load so server spawn CFrame and Roblox's camera module have initialized
		RunService.RenderStepped:Wait()
		RunService.RenderStepped:Wait()
		if activeGame or trainState.inTraining then
			return
		end
		local camera = Workspace.CurrentCamera
		if not camera then
			return
		end

		local claimedLotId = getClaimedLotId()
		if claimedLotId then
			local lotDef = GameConfig.getResidentialLot(claimedLotId)
			if lotDef then
				local waitStart = os.clock()
				while (hrpInst.Position - lotDef.spawnCFrame.Position).Magnitude > 18 and (os.clock() - waitStart) < 0.6 do
					RunService.RenderStepped:Wait()
					if activeGame or trainState.inTraining or char.Parent == nil then
						return
					end
				end
			end
			local flatPos = hrpInst.Position
			local entrancePos = GameConfig.Environment.CourtEntrancePos
			local lookTarget = Vector3.new(entrancePos.X, flatPos.Y, entrancePos.Z)
			local dir = lookTarget - flatPos
			local forward = if dir.Magnitude > 0.1 then dir.Unit else Vector3.new(0, 0, -1)
			local camPos = flatPos - forward * 15 + Vector3.new(0, 6.2, 0)
			camera.CameraType = Enum.CameraType.Custom
			camera.CameraSubject = hum
			camera.FieldOfView = DEFAULT_FOV
			camera.CFrame = CFrame.lookAt(camPos, lookTarget + Vector3.new(0, 2.0, 0))
			hud:setArrivalHint("Walk down Fiesta Boulevard to the Covered Court or click GAMES! [E]")
		else
			local flatPos = hrpInst.Position
			local lookAtPos = GameConfig.Environment.CourtEntranceLookAt
			local lookTarget = Vector3.new(lookAtPos.X, flatPos.Y, lookAtPos.Z)
			local dir = lookTarget - flatPos
			local forward = if dir.Magnitude > 0.1 then dir.Unit else Vector3.new(0, 0, -1)
			local camPos = flatPos - forward * 14 + Vector3.new(0, 5.5, 0)
			camera.CameraType = Enum.CameraType.Custom
			camera.CameraSubject = hum
			camera.FieldOfView = DEFAULT_FOV
			camera.CFrame = CFrame.lookAt(camPos, lookTarget + Vector3.new(0, 1.5, 0))
			hud:setArrivalHint("Walk to a glowing Entry Pad or click GAMES! [E]")
		end
	end

	localPlayer.CharacterAdded:Connect(function(char: Model)
		cleanupActiveGachaSpectacle()
		if palayokState.fpHiddenChar then
			setLocalFirstPersonHidden(palayokState.fpHiddenChar, false)
			palayokState.fpHiddenChar = nil
		end
		palayokState.fpActive = false
		setLocalFirstPersonHidden(char, false)
		rangeState.camSequenceMode = "none"
		rangeState.camSeqFocusUntil = 0
		rangeState.camSequenceToken += 1
		rangeState.hatchRevealActive = false
		rangeState.throwPoseUntil = 0
		leaveOpenRange(false)
		if activeGame then
			exitMinigame()
		end
		if trainState.inTraining then
			exitTraining()
		end
		poseState.cachedRig = nil
		resetCharacterPose(char, true)
		local hum = char:FindFirstChildOfClass("Humanoid")
		restoreDefaultCamera(hum)
		task.spawn(function()
			local spawnedHum = char:WaitForChild("Humanoid", 5)
			if localPlayer.Character == char and spawnedHum and spawnedHum:IsA("Humanoid") then
				resetCharacterPose(char, true)
				if not activeGame and not trainState.inTraining and not rangeState.inOpenRange then
					restoreDefaultCamera(spawnedHum)
				end
			end
		end)
		if simState.hotbarSlot == 1 then
			task.delay(0.2, function()
				if localPlayer.Character == char and simState.hotbarSlot == 1 then
					attachHeldGearModel(char, simState.equippedGearId)
				end
			end)
		end
		task.spawn(alignSpawnCameraToBoulevard, char)
		if localPlayer:GetAttribute("FiestaOnboardingDone") ~= true then
			task.delay(0.35, function()
				if localPlayer.Character == char and localPlayer:GetAttribute("FiestaOnboardingDone") ~= true then
					startOnboardingTutorial(localPlayer, hud)
				end
			end)
		end
	end)
	localPlayer:GetAttributeChangedSignal("ClaimedLot"):Connect(function()
		if localPlayer.Character and not activeGame and not trainState.inTraining then
			task.spawn(alignSpawnCameraToBoulevard, localPlayer.Character)
		end
	end)
	if localPlayer.Character then
		task.spawn(alignSpawnCameraToBoulevard, localPlayer.Character)
		if localPlayer:GetAttribute("FiestaOnboardingDone") ~= true then
			task.delay(0.35, function()
				if localPlayer:GetAttribute("FiestaOnboardingDone") ~= true then
					startOnboardingTutorial(localPlayer, hud)
				end
			end)
		end
	end

	-- =========================================================================
	-- GOLDEN TELEPORT FLASH OVERLAY
	-- =========================================================================
	local playGoldenTeleportFlash: () -> ()
	do
		local oldFlash = playerGui:FindFirstChild("FiestaTeleportFlash")
		if oldFlash then
			oldFlash:Destroy()
		end
		local teleportFlashGui = Instance.new("ScreenGui")
		teleportFlashGui.Name = "FiestaTeleportFlash"
		teleportFlashGui.ResetOnSpawn = false
		teleportFlashGui.IgnoreGuiInset = true
		teleportFlashGui.DisplayOrder = 50
		teleportFlashGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		teleportFlashGui.Parent = playerGui

		local teleportFlashFrame = Instance.new("Frame")
		teleportFlashFrame.Name = "GoldFlashOverlay"
		teleportFlashFrame.Size = UDim2.fromScale(1, 1)
		teleportFlashFrame.BackgroundColor3 = GameConfig.Colors.SunYellow
		teleportFlashFrame.BackgroundTransparency = 1
		teleportFlashFrame.BorderSizePixel = 0
		teleportFlashFrame.Visible = false
		teleportFlashFrame.Parent = teleportFlashGui

		local activeFlashTween: Tween? = nil
		playGoldenTeleportFlash = function()
			if activeFlashTween then
				activeFlashTween:Cancel()
				activeFlashTween = nil
			end
			teleportFlashFrame.Visible = true
			teleportFlashFrame.BackgroundTransparency = 0.2
			local tween = TweenService:Create(
				teleportFlashFrame,
				TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ BackgroundTransparency = 1 }
			)
			activeFlashTween = tween
			tween.Completed:Connect(function(playbackState: Enum.PlaybackState)
				if playbackState == Enum.PlaybackState.Completed and activeFlashTween == tween then
					teleportFlashFrame.Visible = false
					activeFlashTween = nil
				end
			end)
			tween:Play()
		end
	end

	-- =========================================================================
	-- WORLD MAP TELEPORTER, GAME UNLOCK & [TEMP QA] INFINITE MONEY HANDLERS
	-- =========================================================================
	local function resolveMapWaypoint(waypointId: string): (CFrame?, string?)
		if waypointId == "MyBahay" then
			local claimedLotId = getClaimedLotId()
			local lotDef = if claimedLotId then GameConfig.getResidentialLot(claimedLotId) else nil
			if lotDef then
				return lotDef.homeReturnCFrame, lotDef.label
			end
			return nil, nil
		end
		if waypointId == "GachaPalayok" then
			local cfgPlaza = (GameConfig :: any).Plaza
			local gachaCF = if typeof(cfgPlaza) == "table" and typeof(cfgPlaza.GachaWarpCFrame) == "CFrame"
				then cfgPlaza.GachaWarpCFrame
				else CFrame.lookAt(Vector3.new(-62, 5.2, -30), Vector3.new(-74, 5.2, -30))
			return gachaCF, "Gacha Palayok"
		end

		local cfgAny = GameConfig :: any
		local waypoints = cfgAny.MapWaypoints
		if typeof(waypoints) == "table" then
			local direct = waypoints[waypointId]
			if typeof(direct) == "table" then
				local cf: CFrame? = if typeof(direct.cframe) == "CFrame"
					then direct.cframe
					elseif typeof(direct.warpCFrame) == "CFrame" then direct.warpCFrame
					elseif typeof(direct.pos) == "Vector3" then CFrame.new(direct.pos)
					else nil
				local label: string = if typeof(direct.label) == "string"
					then direct.label
					elseif typeof(direct.name) == "string" then direct.name
					else waypointId
				if cf then
					return cf, label
				end
			end
			for _, wp in ipairs(waypoints) do
				if typeof(wp) == "table" and wp.id == waypointId then
					local cf: CFrame? = if typeof(wp.cframe) == "CFrame"
						then wp.cframe
						elseif typeof(wp.warpCFrame) == "CFrame" then wp.warpCFrame
						elseif typeof(wp.pos) == "Vector3" then CFrame.new(wp.pos)
						else nil
					local label: string = if typeof(wp.label) == "string"
						then wp.label
						elseif typeof(wp.name) == "string" then wp.name
						else waypointId
					if cf then
						return cf, label
					end
				end
			end
		end

		-- Fallback lookup from GameProgression / Minigames / Environment
		local progression = cfgAny.GameProgression
		if typeof(progression) == "table" and typeof(progression[waypointId]) == "table" then
			local pDef = progression[waypointId]
			if typeof(pDef.warpCFrame) == "CFrame" then
				return pDef.warpCFrame, (if typeof(pDef.title) == "string" then pDef.title else waypointId)
			end
		end
		if waypointId == "OpenRange" then
			local z = GameConfig.OpenRange.FiringLineZ + 6
			return CFrame.lookAt(
				Vector3.new(0, GameConfig.OpenRange.BaseY + 3.2, z),
				Vector3.new(0, GameConfig.OpenRange.BaseY + 3.2, z - 40)
			), "Open Fiesta Range"
		end
		local mgDef = GameConfig.getMinigame(waypointId)
		if mgDef then
			local p = mgDef.entryPadPos + Vector3.new(0, 3.0, 0)
			return CFrame.lookAt(p, Vector3.new(mgDef.centerPos.X, p.Y, mgDef.centerPos.Z)), mgDef.title
		end
		return nil, nil
	end

	local function teleportToMapWaypoint(waypointId: string)
		local progDef = GameConfig.getGameProgression(waypointId)
		if progDef and not isGameUnlocked(waypointId) then
			if waypointId == "OpenRange" then
				hud:showToast("Unlock Palo Sebo & Open Fiesta Range in GAMES first!", GameConfig.Colors.FiestaRed)
			else
				hud:showToast("Unlock " .. progDef.title .. " in GAMES first!", GameConfig.Colors.FiestaRed)
			end
			return
		end

		dismissOnboardingTutorial(localPlayer, hud)
		leaveOpenRange()
		if trainState.inTraining then
			exitTraining()
		end
		if activeGame then
			exitMinigame()
		end
		resetCharacterPose(localPlayer.Character, true)

		local targetCF, label = resolveMapWaypoint(waypointId)
		if not targetCF then
			if waypointId == "MyBahay" then
				hud:showToast("No Bahay lot claimed yet!", GameConfig.Colors.SunYellow)
			else
				hud:showToast("Waypoint unavailable: " .. waypointId, GameConfig.Colors.FiestaRed)
			end
			return
		end

		local _, hum, hrp = getCharParts()
		if not hrp then
			return
		end

		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
		hrp.CFrame = targetCF

		local camera = Workspace.CurrentCamera
		if camera and hum then
			local pos = targetCF.Position
			local forward = targetCF.LookVector
			local camBackDist = if waypointId == "GachaPalayok" then 12 else 14
			local camHeight = if waypointId == "GachaPalayok" then 4.8 else 5.5
			local lookLift = if waypointId == "GachaPalayok" then 2.0 else 1.5
			local camPos = pos - forward * camBackDist + Vector3.new(0, camHeight, 0)
			frameInitialThirdPersonCamera(
				camera,
				hum,
				Vector3.zero,
				CFrame.lookAt(camPos, pos + forward * 12 + Vector3.new(0, lookLift, 0))
			)
		end

		playGoldenTeleportFlash()
		spawnAirRing(targetCF.Position, GameConfig.Colors.SunYellow, 2.5, 14, 0.42)
		hud:showToast("Warped to " .. (label or waypointId) .. "!", GameConfig.Colors.SunYellow)
	end

	-- Wire HUD callbacks (supports both module-level FiestaHUD.set* and instance hud:set*)
	do
		local hudModuleAny = FiestaHUD :: any
		local hudInstAny = hud :: any

		-- [TEMP QA TEST HELPER - REMOVE BEFORE RELEASE]
		local function handleAddInfiniteMoney()
			remotes.AddInfiniteMoney:FireServer()
			hud:pulsePhpCounter()
			hud:showToast("+100T Php [TEMP QA]", GameConfig.Colors.SunYellow)
		end
		if type(hudModuleAny.setAddInfiniteMoneyHandler) == "function" then
			hudModuleAny.setAddInfiniteMoneyHandler(handleAddInfiniteMoney)
		end
		if type(hudInstAny.setAddInfiniteMoneyHandler) == "function" then
			hudInstAny:setAddInfiniteMoneyHandler(handleAddInfiniteMoney)
		end

		local function handleUnlockGame(gameId: string)
			remotes.UnlockGame:FireServer(gameId)
		end
		if type(hudModuleAny.setUnlockGameHandler) == "function" then
			hudModuleAny.setUnlockGameHandler(handleUnlockGame)
		end
		if type(hudInstAny.setUnlockGameHandler) == "function" then
			hudInstAny:setUnlockGameHandler(handleUnlockGame)
		end

		if type(hudModuleAny.setMapTeleportHandler) == "function" then
			hudModuleAny.setMapTeleportHandler(teleportToMapWaypoint)
		end
		if type(hudInstAny.setMapTeleportHandler) == "function" then
			hudInstAny:setMapTeleportHandler(teleportToMapWaypoint)
		end

		-- Wire all new Shoot-an-Animal / Fiesta Range HUD handlers (both static FiestaHUD.set* and instance hud:set*)
		local function bindBoth(setterName: string, fn: any)
			if type(hudModuleAny[setterName]) == "function" then
				hudModuleAny[setterName](fn)
			end
			if type(hudInstAny[setterName]) == "function" then
				hudInstAny[setterName](hudInstAny, fn)
			end
		end

		bindBoth("setBuyGearHandler", function(gearId: string)
			if remotes.BuyGear then
				remotes.BuyGear:FireServer(gearId)
			end
		end)
		bindBoth("setEquipGearHandler", function(gearId: string)
			if remotes.EquipGear then
				remotes.EquipGear:FireServer(gearId)
			end
		end)
		bindBoth("setSellTrophyHandler", function(uid: string)
			if remotes.SellTrophy then
				remotes.SellTrophy:FireServer(uid)
			end
		end)
		bindBoth("setPickUpTrophyHandler", function(uid: string)
			if remotes.PickUpTrophy then
				remotes.PickUpTrophy:FireServer(uid)
			end
		end)
		bindBoth("setEquipTrailHandler", function(biomeId: string)
			if remotes.EquipTrail then
				remotes.EquipTrail:FireServer(biomeId)
			end
		end)
		bindBoth("setUnlockBannerBuyHandler", function(kind: string, targetId: string?)
			local k = string.lower(tostring(kind or ""))
			if k == "dummy" then
				if remotes.UpgradeDummy then
					remotes.UpgradeDummy:FireServer()
				end
			elseif k == "penslots" or k == "pen" or k == "slots" then
				if remotes.UpgradePenSlots then
					remotes.UpgradePenSlots:FireServer()
				end
			elseif k == "gear" then
				if remotes.BuyGear and typeof(targetId) == "string" and targetId ~= "" then
					remotes.BuyGear:FireServer(targetId)
				end
			elseif k == "bahay" then
				remotes.UpgradeBahay:FireServer()
			end
		end)
		bindBoth("setHotbarSelectHandler", selectHotbarSlot)
		bindBoth("setRangeLeaveHandler", function()
			leaveOpenRange(true)
		end)
		bindBoth("setTrainLeaveHandler", exitTraining)
		bindBoth("onCloseShop", markShopClosed)
		bindBoth("setCloseShopHandler", markShopClosed)
		bindBoth("setOnboardingSkipHandler", function()
			dismissOnboardingTutorial(localPlayer, hud)
		end)

		-- Connect server feedback listeners for new remotes
		local function connectToastRemote(rem: RemoteEvent?, defaultOkMsg: string)
			if not rem then
				return
			end
			rem.OnClientEvent:Connect(function(data: unknown)
				if typeof(data) ~= "table" then
					return
				end
				local res = data :: { ok: boolean?, message: string? }
				local msg = if typeof(res.message) == "string" and res.message ~= "" then res.message else defaultOkMsg
				if res.ok then
					hud:pulsePhpCounter()
					hud:showToast(msg, GameConfig.Colors.LeafGreen)
				elseif typeof(res.message) == "string" and res.message ~= "" then
					hud:showToast(res.message, GameConfig.Colors.FiestaRed)
				end
			end)
		end

		connectToastRemote(remotes.BuyGear, "Gear Unlocked & Equipped!")
		connectToastRemote(remotes.EquipGear, "Gear Equipped!")
		connectToastRemote(remotes.UpgradeDummy, "Training Dummy Upgraded!")
		connectToastRemote(remotes.UpgradePenSlots, "Pen Capacity Upgraded!")
		connectToastRemote(remotes.SellTrophy, "Folklore Sold!")
		connectToastRemote(remotes.PickUpTrophy, "Folklore Updated!")
		connectToastRemote(remotes.EquipTrail, "Trail Equipped!")

		-- Re-bind game selector so selecting OpenRange teleports cleanly to the Open Fiesta Range (and guards locked games)
		hud:onGameSelected(function(id: MinigameId)
			dismissOnboardingTutorial(localPlayer, hud)
			local idStr = id :: string
			if not isGameUnlocked(idStr) then
				if idStr == "OpenRange" then
					hud:showToast("Unlock Palo Sebo & Open Fiesta Range in GAMES first!", GameConfig.Colors.FiestaRed)
				else
					local prog = GameConfig.getGameProgression(idStr)
					local title = if prog then prog.title else idStr
					hud:showToast("Unlock " .. title .. " in GAMES first!", GameConfig.Colors.FiestaRed)
				end
				return
			end
			if idStr == "OpenRange" then
				teleportToMapWaypoint("OpenRange")
				return
			end
			if activeGame then
				exitMinigame()
			end
			enterMinigame(id)
		end)
	end

	-- =========================================================================
	-- AUTO-ADVANCING CLASSICAL LOBBY MUSIC PLAYLIST & MUTE TOGGLE WIRING
	-- =========================================================================
	do
		local existingMusic = SoundService:FindFirstChild("FiestaBgMusic")
		local bgMusic: Sound
		if existingMusic and existingMusic:IsA("Sound") then
			bgMusic = existingMusic
		else
			if existingMusic then
				existingMusic:Destroy()
			end
			bgMusic = Instance.new("Sound")
			bgMusic.Name = "FiestaBgMusic"
			bgMusic.Parent = SoundService
		end

		local playlistTracks: { GameConfig.AudioTrackDef } = GameConfig.Audio.Tracks
		if #playlistTracks == 0 then
			playlistTracks = {
				{ title = "Clair de Lune", id = GameConfig.Audio.DefaultMusicId },
			}
		end
		local currentTrackIndex = 1
		local isMusicMuted = false

		local function playClassicalTrack(trackIdx: number)
			if #playlistTracks == 0 then
				return
			end
			currentTrackIndex = ((trackIdx - 1) % #playlistTracks) + 1
			local trackDef = playlistTracks[currentTrackIndex]
			bgMusic:Stop()
			bgMusic.SoundId = trackDef.id
			bgMusic.TimePosition = 0
			bgMusic.Looped = false
			bgMusic.Volume = if isMusicMuted then 0 else GameConfig.Audio.DefaultVolume
			bgMusic:Play()
		end

		bgMusic.Ended:Connect(function()
			playClassicalTrack(currentTrackIndex + 1)
		end)

		FiestaHUD.setMusicToggleHandler(function(muted: boolean)
			isMusicMuted = muted
			bgMusic.Volume = if isMusicMuted then 0 else GameConfig.Audio.DefaultVolume
		end)
		FiestaHUD.setMusicMuted(false)
		playClassicalTrack(1)
	end

	RunService.Stepped:Connect(function(_elapsed: number, dt: number)
		stepFullBodyAnimator(math.min(dt, 0.05))
	end)

	RunService.RenderStepped:Connect(function(dt: number)
		local clampedDt = math.min(dt, 0.05)
		if trainState.inTraining then
			local char, hum, hrp = getCharParts()
			if not hum or not hrp then
				exitTraining()
				return
			end
			stepTraining(clampedDt, char, hum, hrp, Workspace.CurrentCamera)
			return
		end

		if not activeGame then
			if os.clock() < rangeState.hitStopUntil then
				return
			end
			checkPlazaPads()
			local char, _, hrp = getCharParts()
			if hrp then
				updateOnboardingArrow(clampedDt, hrp)
				stepOpenRange(clampedDt, char, hrp)
				if not rangeState.inOpenRange then
					simState.yardPopupTimer += clampedDt
					if simState.yardPopupTimer >= YARD_POPUP_INTERVAL_SEC then
						simState.yardPopupTimer = 0
						local ownLotId = getClaimedLotId()
						if ownLotId then
							spawnYardFolkloreIncomePopups(ownLotId, hrp.Position, simState.trophyInstances)
						end
					end
				end
			elseif rangeState.inOpenRange then
				leaveOpenRange()
			end
			-- Compact two-handed Carry Pose while holding an equipped Fiesta Trophy in the plaza
			local carryingNow = shopState.equippedTrophy ~= nil
			if not rangeState.inOpenRange and rangeState.throwPoseUntil == 0 then
				if carryingNow then
					applyCarryArmPose(localPlayer.Character)
				elseif wasCarryingTrophy then
					resetCharacterPose(localPlayer.Character)
				end
			end
			wasCarryingTrophy = carryingNow

			-- Decay any plaza FOV pop (e.g., from Gacha Palayok smash)
			if fovPopOffset ~= 0 then
				fovPopOffset += (0 - fovPopOffset) * math.clamp(clampedDt * 7, 0, 1)
				if math.abs(fovPopOffset) < 0.05 then
					fovPopOffset = 0
				end
				local cam = Workspace.CurrentCamera
				if cam and not rangeState.inOpenRange and not rangeState.camActive and activeGachaSpectacleCleanup == nil then
					local targetFov = DEFAULT_FOV + fovPopOffset
					cam.FieldOfView += (targetFov - cam.FieldOfView) * math.clamp(clampedDt * 10, 0, 1)
				end
			end
			return
		end

		local char, hum, hrp = getCharParts()
		if not hum or not hrp then
			exitMinigame()
			return
		end

		local camera = Workspace.CurrentCamera
		if activeGame == "PaloSebo" then
			stepPaloSebo(clampedDt, char, hum, hrp, camera)
		elseif activeGame == "TumbangPreso" then
			stepTumbangPreso(clampedDt, char, hum, hrp, camera)
		elseif activeGame == "LuksongTinik" then
			stepLuksongTinik(clampedDt, char, hum, hrp, camera)
		elseif activeGame == "HampasPalayok" then
			stepHampasPalayok(clampedDt, char, hum, hrp, camera)
		end
	end)
end

return FiestaController
