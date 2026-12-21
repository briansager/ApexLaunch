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

local Debris = game:GetService("Debris")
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

	local Remotes = ReplicatedStorage:WaitForChild("Remotes")
	local AwardBarya = Remotes:WaitForChild("AwardBarya") :: RemoteEvent
	local BuyItem = Remotes:WaitForChild("BuyItem") :: RemoteFunction
	local SyncData = Remotes:WaitForChild("SyncData") :: RemoteEvent
	local TrainPower = Remotes:WaitForChild("TrainPower") :: RemoteEvent
	local OpenPalayok = Remotes:WaitForChild("OpenPalayok") :: RemoteEvent
	local EquipTrophy = Remotes:WaitForChild("EquipTrophy") :: RemoteEvent
	local PlaceTrophy = Remotes:WaitForChild("PlaceTrophy") :: RemoteEvent
	local MythicAnnouncement = Remotes:WaitForChild("MythicAnnouncement") :: RemoteEvent
	local UpgradeBahay = Remotes:WaitForChild("UpgradeBahay") :: RemoteEvent
	local CollectLotIncome = Remotes:WaitForChild("CollectLotIncome") :: RemoteEvent
	local PlaceLotTrophy = Remotes:WaitForChild("PlaceLotTrophy") :: RemoteEvent
	local EquipBestTrophies = Remotes:WaitForChild("EquipBestTrophies") :: RemoteEvent
	local RangeHit = Remotes:WaitForChild("RangeHit") :: RemoteEvent
	local UnlockGame = Remotes:WaitForChild("UnlockGame") :: RemoteEvent
	-- [TEMP QA TEST HELPER - REMOVE BEFORE RELEASE]
	local AddInfiniteMoney = Remotes:WaitForChild("AddInfiniteMoney") :: RemoteEvent

	local function formatPhp(amount: number): string
		local cfg = GameConfig :: any
		if type(cfg.formatPhp) == "function" then
			return cfg.formatPhp(amount)
		end
		return "Php " .. tostring(math.floor(amount + 0.5))
	end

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

local function pushHudState()
	local stateAny = shopState :: any
	stateAny.unlockedGames = unlockedGames
	stateAny.gameStats = gameStats
	stateAny.displayedTrophies = displayedTrophies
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
local nearbyLotCollect = false
local nearbyLotPedestalSlot: number? = nil
local pedestalCursor = 0
local wasCarryingTrophy = false
local padLockUntil = 0
local shopPadCooldown = 0
local isExiting = false
local sessionToken = 0
local exitCooldownUntil: { [MinigameId]: number } = {}
local inTraining = false
local trainingCooldownUntil = 0
local trainAutoTimer = 0
local trainBonusTimer = 0
local trainBonusVisible = false
local trainBonusHideAt = 0
local trainThrowAnim = 0
local trainWorkoutClock = 0
local trainRepCounter = 0
local activeTrainingLotId: number? = nil
local activeTrainStandPos = GameConfig.ZoneGeometry.TrainingCorner.StandPos
local activeTrainTargetPos = GameConfig.ZoneGeometry.TrainingCorner.TargetPos
local activeTrainExitCF: CFrame? = nil

-- Simultaneous Multi-Player Open Fiesta Range state
local RANGE_ZOOM_MIN = 10
local RANGE_ZOOM_MAX = 42
local RANGE_ARC_SEGMENTS = 15

local inOpenRange = false
local rangeCamActive = false
local rangeZoomDist = 22
local rangeZoomTarget = 22
local rangePinchStartZoom = 22
local rangeFireHeld = false
local rangeLastThrowAt = 0
local rangeThrowPoseStart = 0
local rangeThrowPoseUntil = 0
local rangeHitStopUntil = 0
local rangeMaxBarPart: Part? = nil
local rangeMaxBarEdgeAnchor: Part? = nil
local rangeMaxBarLabel: TextLabel? = nil
local rangeMaxArcParts: { Part } = {}
local lastRangeBarCenterX = math.huge
local lastRangeHudDist = -1
local lastRangeHudZone = ""
local lastRangeImpactPos = Vector3.new(0, GameConfig.OpenRange.BaseY + 3, GameConfig.OpenRange.FiringLineZ - 30)
local lastEquipBestVisible: boolean? = nil

-- Saved movement & third-person camera state
type SavedMovementState = {
	walkSpeed: number,
	jumpPower: number,
	jumpHeight: number,
	useJumpPower: boolean,
	autoRotate: boolean,
	cameraOffset: Vector3,
}

local DEFAULT_FOV = 70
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

-- Persistent client folder for Open Fiesta Range personal MAX RANGE bar
local rangeVisualsFolder = Instance.new("Folder")
rangeVisualsFolder.Name = "FiestaRangeVisuals"
rangeVisualsFolder.Parent = Workspace

-- Per-minigame runtime state
local paloHeight = 0
local paloVel = 0
local paloWins = 0
local paloCelebrating = false
local paloHandToggle = false
local paloClimbSway = 0
local paloClimbPhase = 0
local paloClimbTargetPhase = 0
local paloSummitFreezeUntil = 0

local tumbangStage: "Aim" | "Power" | "Windup" | "Flying" | "Resetting" = "Aim"
local tumbangClock = 0
local tumbangWindupT = 0
local tumbangReleaseClock = 0
local tumbangAim01 = 0.5
local tumbangManualAim = false
local tumbangPower01 = 0.5
local tumbangStreak = 0
local activeThrowLine: GameConfig.ThrowLineDef = GameConfig.ThrowLines[1]
local tumbangArrow: Part? = nil
local tumbangSlipper: Part? = nil
local tumbangFlightT = 0
local tumbangStartPos = Vector3.zero
local tumbangEndPos = Vector3.zero
local tumbangCanTumbling = false
local tumbangCanVel = Vector3.zero
local tumbangCanPos = Vector3.zero
local tumbangCanRot = Vector3.zero

local luksongRound = 1
local luksongX = GameConfig.ZoneGeometry.LuksongTinik.LaneStartX
local luksongY = 0
local luksongVy = 0
local luksongJumped = false
local luksongClearedThisRun = false
local luksongPaused = false
local luksongClipped = false
local luksongKnockVx = 0
local luksongSpin = 0
local luksongSprintClock = 0
local luksongLandedUntil = 0

local palayokClock = 0
local palayokStreak = 0
local palayokAngle = 0
local palayokAimAngle = 0
local palayokCooldown = 0
local palayokSwingAnim = 0
local palayokHitStopUntil = 0
local palayokStick: Part? = nil

local function isShiftLockActive(): boolean
	return UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter
end

local function triggerFovPop(deltaFov: number)
	fovPopOffset = math.clamp(fovPopOffset + deltaFov, -8, 12)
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
end

local function frameInitialThirdPersonCamera(camera: Camera?, hum: Humanoid, initialOffset: Vector3, initialCFrame: CFrame)
	hum.CameraOffset = initialOffset
	if not camera then
		return
	end
	camera.CameraType = Enum.CameraType.Custom
	camera.CameraSubject = hum
	camera.FieldOfView = DEFAULT_FOV
	camera.CFrame = initialCFrame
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

local function spawnBurst(origin: Vector3, count: number, colors: { Color3 }, speed: number, pieceScale: number?, lifetime: number?)
	local s = pieceScale or 0.85
	local life = lifetime or 1.4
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
		piece.Parent = vfxFolder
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
	ring.Parent = vfxFolder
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

local function clearClientVFX()
	vfxFolder:ClearAllChildren()
	tumbangArrow = nil
	tumbangSlipper = nil
	palayokStick = nil
end

local function resetTinCanTransform()
	local can = getWorldBoothPart("TumbangPreso", "TinCan")
	if can then
		local geo = GameConfig.ZoneGeometry.TumbangPreso
		can.CFrame = CFrame.new(geo.CanBasePos + Vector3.new(0, geo.CanHeight * 0.5 + 0.3, 0))
			* CFrame.Angles(0, 0, math.pi / 2)
	end
	tumbangCanTumbling = false
end

local function updateLuksongBarHeight()
	local geo = GameConfig.ZoneGeometry.LuksongTinik
	local h = geo.BaseBarHeight + (luksongRound - 1) * geo.BarRisePerRound
	local bar = getWorldBoothPart("LuksongTinik", "JumpBar")
	if bar then
		bar.CFrame = CFrame.new(geo.BarX, GameConfig.Plaza.FloorTopY + h, geo.LaneZ)
		bar.Color = GameConfig.Colors.LeafGreen
	end

	-- Visibly stack glowing 3D "Tinik" hurdle segments up to the current round height
	local visibleSegments = math.clamp(luksongRound + 1, 2, 6)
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

local function updatePalayokVisual(angleRad: number, potVisible: boolean)
	local pot = getWorldBoothPart("HampasPalayok", "PalayokPot")
	local rope = getWorldBoothPart("HampasPalayok", "PalayokRope")
	local geo = GameConfig.ZoneGeometry.HampasPalayok
	local pivot = geo.ArchCenterPos + Vector3.new(0, geo.ArchHeight, 0)
	local offsetX = math.sin(angleRad) * geo.RopeLength
	local offsetY = -math.cos(angleRad) * geo.RopeLength
	local potPos = pivot + Vector3.new(offsetX, offsetY, 0)

	if rope then
		rope.CFrame = CFrame.lookAt((pivot + potPos) * 0.5, potPos) * CFrame.Angles(math.pi / 2, 0, 0)
		rope.Transparency = if potVisible then 0 else 1
	end
	if pot then
		pot.CFrame = CFrame.new(potPos)
		pot.Transparency = if potVisible then 0 else 1
	end
end

-- ============================================================================
-- PROCEDURAL FULL-BODY CHARACTER ANIMATOR (R15 + R6, RunService.Stepped)
-- ============================================================================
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

local cachedRig: RigJoints? = nil
local currentPose: ResolvedPose = makeZeroResolvedPose()
local targetPose: ResolvedPose = makeZeroResolvedPose()
local poseActive = false
local poseUpperBodyOnly = false
local poseBlendWeight = 0
local poseLerpSpeed = 18

local function resolveRigJoints(char: Model?): RigJoints?
	if not char or not char.Parent then
		cachedRig = nil
		return nil
	end
	if cachedRig and cachedRig.character == char then
		if (cachedRig.waist and cachedRig.waist.Parent) or (cachedRig.rightShoulder and cachedRig.rightShoulder.Parent) then
			return cachedRig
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

	cachedRig = rig
	return rig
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

local function setFullBodyPose(pose: FullBodyPose, lerpSpeed: number?)
	targetPose.waist = pose.waist or Vector3.zero
	targetPose.neck = pose.neck or Vector3.zero
	targetPose.rightShoulder = pose.rightShoulder or Vector3.zero
	targetPose.leftShoulder = pose.leftShoulder or Vector3.zero
	targetPose.rightHip = pose.rightHip or Vector3.zero
	targetPose.leftHip = pose.leftHip or Vector3.zero
	targetPose.rightKnee = pose.rightKnee or Vector3.zero
	targetPose.leftKnee = pose.leftKnee or Vector3.zero
	poseUpperBodyOnly = pose.upperBodyOnly == true
	poseLerpSpeed = lerpSpeed or 18
	poseActive = true
end

local function resetCharacterPose(char: Model?, immediate: boolean?)
	poseActive = false
	targetPose = makeZeroResolvedPose()
	if immediate then
		poseUpperBodyOnly = false
		poseBlendWeight = 0
		currentPose = makeZeroResolvedPose()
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

local function stepFullBodyAnimator(dt: number)
	local char = localPlayer.Character
	local rig = resolveRigJoints(char)
	if not rig then
		poseBlendWeight = 0
		return
	end

	if poseActive then
		poseBlendWeight = math.min(1, poseBlendWeight + dt * 16)
		local alpha = math.clamp(dt * poseLerpSpeed, 0, 1)
		currentPose.waist = currentPose.waist:Lerp(targetPose.waist, alpha)
		currentPose.neck = currentPose.neck:Lerp(targetPose.neck, alpha)
		currentPose.rightShoulder = currentPose.rightShoulder:Lerp(targetPose.rightShoulder, alpha)
		currentPose.leftShoulder = currentPose.leftShoulder:Lerp(targetPose.leftShoulder, alpha)
		currentPose.rightHip = currentPose.rightHip:Lerp(targetPose.rightHip, alpha)
		currentPose.leftHip = currentPose.leftHip:Lerp(targetPose.leftHip, alpha)
		currentPose.rightKnee = currentPose.rightKnee:Lerp(targetPose.rightKnee, alpha)
		currentPose.leftKnee = currentPose.leftKnee:Lerp(targetPose.leftKnee, alpha)
	elseif poseBlendWeight > 0 then
		poseBlendWeight = math.max(0, poseBlendWeight - dt * 7.5)
		local alpha = math.clamp(dt * 14, 0, 1)
		currentPose.waist = currentPose.waist:Lerp(Vector3.zero, alpha)
		currentPose.neck = currentPose.neck:Lerp(Vector3.zero, alpha)
		currentPose.rightShoulder = currentPose.rightShoulder:Lerp(Vector3.zero, alpha)
		currentPose.leftShoulder = currentPose.leftShoulder:Lerp(Vector3.zero, alpha)
		currentPose.rightHip = currentPose.rightHip:Lerp(Vector3.zero, alpha)
		currentPose.leftHip = currentPose.leftHip:Lerp(Vector3.zero, alpha)
		currentPose.rightKnee = currentPose.rightKnee:Lerp(Vector3.zero, alpha)
		currentPose.leftKnee = currentPose.leftKnee:Lerp(Vector3.zero, alpha)
		if poseBlendWeight <= 0.001 then
			poseBlendWeight = 0
			poseUpperBodyOnly = false
			resetRigTransforms(rig)
			return
		end
	else
		return
	end

	local w = poseBlendWeight
	local isR15 = rig.isR15
	if rig.rightShoulder and rig.rightShoulder.Parent then
		rig.rightShoulder.Transform = CFrame.identity:Lerp(
			buildJointTransform(isR15, "rightShoulder", currentPose.rightShoulder),
			w
		)
	end
	if rig.leftShoulder and rig.leftShoulder.Parent then
		rig.leftShoulder.Transform = CFrame.identity:Lerp(
			buildJointTransform(isR15, "leftShoulder", currentPose.leftShoulder),
			w
		)
	end

	if not poseUpperBodyOnly then
		if rig.waist and rig.waist.Parent then
			rig.waist.Transform = CFrame.identity:Lerp(buildJointTransform(isR15, "waist", currentPose.waist), w)
		end
		if rig.neck and rig.neck.Parent then
			rig.neck.Transform = CFrame.identity:Lerp(buildJointTransform(isR15, "neck", currentPose.neck), w)
		end
		if rig.rightHip and rig.rightHip.Parent then
			rig.rightHip.Transform = CFrame.identity:Lerp(
				buildJointTransform(isR15, "rightHip", currentPose.rightHip),
				w
			)
		end
		if rig.leftHip and rig.leftHip.Parent then
			rig.leftHip.Transform = CFrame.identity:Lerp(
				buildJointTransform(isR15, "leftHip", currentPose.leftHip),
				w
			)
		end
		if rig.rightKnee and rig.rightKnee.Parent then
			rig.rightKnee.Transform = CFrame.identity:Lerp(
				buildJointTransform(isR15, "rightKnee", currentPose.rightKnee),
				w
			)
		end
		if rig.leftKnee and rig.leftKnee.Parent then
			rig.leftKnee.Transform = CFrame.identity:Lerp(
				buildJointTransform(isR15, "leftKnee", currentPose.leftKnee),
				w
			)
		end
	end
end

local function spawnFloatingTextCue(worldPos: Vector3, text: string, accentColor: Color3)
	local anchor = Instance.new("Part")
	anchor.Name = "FloatingTextCue"
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CFrame = CFrame.new(worldPos + Vector3.new(0, 2.2, 0))
	anchor.Parent = vfxFolder
	Debris:AddItem(anchor, 0.9)

	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(170, 38)
	bb.AlwaysOnTop = true
	bb.Parent = anchor

	local lbl = Instance.new("TextLabel")
	lbl.BackgroundTransparency = 1
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.Font = Enum.Font.FredokaOne
	lbl.Text = text
	lbl.TextColor3 = accentColor
	lbl.TextStrokeColor3 = GameConfig.Colors.DarkOutline
	lbl.TextStrokeTransparency = 0
	lbl.TextSize = 25
	lbl.Parent = bb

	task.spawn(function()
		local elapsed = 0
		local duration = 0.72
		local startPos = anchor.Position
		while elapsed < duration and anchor.Parent do
			local dt = RunService.RenderStepped:Wait()
			elapsed += dt
			local t = math.clamp(elapsed / duration, 0, 1)
			anchor.Position = startPos + Vector3.new(0, t * 4.2, 0)
			lbl.TextTransparency = if t > 0.55 then (t - 0.55) / 0.45 else 0
			lbl.TextStrokeTransparency = if t > 0.55 then (t - 0.55) / 0.45 else 0
		end
	end)
end

local function spawnFloatingPhpCue(worldPos: Vector3, amount: number, accentColor: Color3)
	spawnFloatingTextCue(worldPos, "+" .. formatPhp(amount), accentColor)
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

	AwardBarya:FireServer(minigameId, finalAmount)
	local displayAmount = if shopState.owned["GoldenTsinelas"] then math.floor(finalAmount * 1.15 + 0.5) else finalAmount

	-- One clean currency-counter pulse + optional rising "+Php X" world cue (~0.7s)
	hud:pulsePhpCounter()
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
	paloHeight = 0
	paloVel = 0
	paloWins = 0
	paloCelebrating = false
	paloClimbPhase = 0
	paloClimbTargetPhase = 0

	tumbangStage = "Aim"
	tumbangClock = 0
	tumbangWindupT = 0
	tumbangReleaseClock = 0
	tumbangAim01 = 0.5
	tumbangManualAim = false
	tumbangPower01 = 0.5
	tumbangStreak = 0
	tumbangFlightT = 0
	tumbangCanTumbling = false

	luksongRound = 1
	luksongX = GameConfig.ZoneGeometry.LuksongTinik.LaneStartX
	luksongY = 0
	luksongVy = 0
	luksongJumped = false
	luksongClearedThisRun = false
	luksongPaused = false
	luksongClipped = false
	luksongKnockVx = 0
	luksongSpin = 0
	luksongSprintClock = 0
	luksongLandedUntil = 0

	palayokClock = 0
	palayokStreak = 0
	palayokAngle = 0
	palayokAimAngle = 0
	palayokCooldown = 0
	palayokSwingAnim = 0

	clearClientVFX()
	restoreHiddenBoothBillboards()
	resetTinCanTransform()
	updateLuksongBarHeight()
	updatePalayokVisual(0, true)

	local char, hum, hrp = getCharParts()
	resetCharacterPose(char)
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

	local camera = Workspace.CurrentCamera
	if camera then
		camera.CameraType = Enum.CameraType.Custom
		if hum then
			camera.CameraSubject = hum
		end
		camera.FieldOfView = DEFAULT_FOV
	end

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
	return GameConfig.getMaxRangeStuds(shopState.throwPower or 0, getStageBonusRange())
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
	if not activeGame and not inTraining and not isExiting then
		visible = isNearOwnBahay(playerPos) or hasUnequippedOwnedTrophies()
	end
	if lastEquipBestVisible ~= visible then
		lastEquipBestVisible = visible
		hud:setEquipBestVisible(visible)
	end
end

local function updateRangeMaxBar(playerX: number?)
	if not inOpenRange then
		return
	end
	local maxRangeStuds = getCurrentMaxRangeStuds()
	local firingLineZ = GameConfig.OpenRange.FiringLineZ
	local barZ = firingLineZ - maxRangeStuds
	local barY = GameConfig.OpenRange.BaseY + 0.35
	local barWidth = GameConfig.OpenRange.Width
	local halfWidth = barWidth * 0.5
	local zoneDef = GameConfig.getRangeZone(math.max(0, maxRangeStuds - 1))

	local centerX = playerX
	if centerX == nil then
		local _, _, hrp = getCharParts()
		centerX = if hrp then hrp.Position.X else 0
	end
	local clampedCenterX = math.clamp(centerX :: number, -halfWidth + 16, halfWidth - 16)
	lastRangeBarCenterX = clampedCenterX

	if not rangeMaxBarPart or not rangeMaxBarPart.Parent then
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
		rangeMaxBarPart = bar
	end

	if #rangeMaxArcParts < RANGE_ARC_SEGMENTS then
		for i = #rangeMaxArcParts + 1, RANGE_ARC_SEGMENTS do
			local seg = Instance.new("Part")
			seg.Name = "PersonalMaxRangeArc_" .. tostring(i)
			seg.Material = Enum.Material.Neon
			seg.Transparency = 0.12
			seg.Anchored = true
			seg.CanCollide = false
			seg.CanTouch = false
			seg.CanQuery = false
			seg.Parent = rangeVisualsFolder
			rangeMaxArcParts[i] = seg
		end
	end

	if not rangeMaxBarEdgeAnchor or not rangeMaxBarEdgeAnchor.Parent then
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
		rangeMaxBarEdgeAnchor = edgeAnchor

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
		rangeMaxBarLabel = lbl
	end

	if rangeMaxBarPart then
		rangeMaxBarPart.CFrame = CFrame.new(0, barY, barZ)
		rangeMaxBarPart.Color = zoneDef.color
	end

	-- Crisp glowing ground arc centered on the player's lane with apex at barZ (never exceeding maxRangeStuds)
	local arcHalfSpan = math.clamp(maxRangeStuds * 0.42, 20, 44)
	local arcDepth = math.clamp(maxRangeStuds * 0.14, 4.5, 14)
	local arcY = GameConfig.OpenRange.BaseY + 0.24
	for i = 1, RANGE_ARC_SEGMENTS do
		local seg = rangeMaxArcParts[i]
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
	if rangeMaxBarEdgeAnchor then
		rangeMaxBarEdgeAnchor.CFrame = CFrame.new(edgeX, GameConfig.OpenRange.BaseY + 1.8, barZ)
		rangeMaxBarEdgeAnchor.Color = zoneDef.color
	end
	if rangeMaxBarLabel then
		rangeMaxBarLabel.Text = string.format("MAX RANGE: %dm", math.floor(maxRangeStuds + 0.5))
	end
end

local function leaveOpenRange()
	if not inOpenRange and not rangeCamActive then
		return
	end
	inOpenRange = false
	rangeFireHeld = false
	rangeHitStopUntil = 0
	lastRangeHudDist = -1
	lastRangeHudZone = ""
	lastRangeBarCenterX = math.huge
	rangeVisualsFolder:ClearAllChildren()
	rangeMaxBarPart = nil
	rangeMaxBarEdgeAnchor = nil
	rangeMaxBarLabel = nil
	table.clear(rangeMaxArcParts)
	if rangeThrowPoseUntil > 0 then
		rangeThrowPoseUntil = 0
	end
	resetCharacterPose(localPlayer.Character)
	if rangeCamActive then
		rangeCamActive = false
		local camera = Workspace.CurrentCamera
		if camera then
			camera.CameraType = Enum.CameraType.Custom
			local _, hum, _ = getCharParts()
			if hum then
				camera.CameraSubject = hum
			end
			camera.FieldOfView = DEFAULT_FOV
		end
	end
	hud:setRangeHUD(false)
end

local function findRangeTargetAncestor(inst: Instance?): Instance?
	local cur: Instance? = inst
	while cur and cur ~= Workspace do
		if cur:GetAttribute("RangeTarget") == true
			or cur:GetAttribute("IsRangeTarget") == true
			or cur:GetAttribute("RangeTargetId") ~= nil
			or cur:GetAttribute("TargetId") ~= nil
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

local function isAnyModalOpen(): boolean
	return hud:isShopOpen()
		or hud:isGamesOpen()
		or hud:isIndexOpen()
		or hud:isGachaOpen()
		or hud:isDisplayedOpen()
		or hud:isMapOpen()
		or hud:isStatsOpen()
end

local function triggerOpenRangeThrow()
	if not inOpenRange or activeGame or inTraining or isExiting or isAnyModalOpen() then
		return
	end
	local now = os.clock()
	if now - rangeLastThrowAt < 0.28 then
		return
	end
	local char, _, hrp = getCharParts()
	if not char or not hrp then
		return
	end

	rangeLastThrowAt = now
	rangeThrowPoseStart = now
	rangeThrowPoseUntil = now + 0.40 -- 0.18s deep pitcher windup + 0.22s explosive whip-forward follow-through

	local firingLineZ = GameConfig.OpenRange.FiringLineZ
	local maxRangeStuds = getCurrentMaxRangeStuds()
	local minAllowedZ = firingLineZ - maxRangeStuds
	local halfRangeWidth = GameConfig.OpenRange.Width * 0.5
	local camera = Workspace.CurrentCamera
	local rayOrigin = hrp.Position + Vector3.new(0, 1.8, 0)
	local rayDir = hrp.CFrame.LookVector

	if camera then
		if isShiftLockActive() then
			local vp = camera.ViewportSize
			local unitRay = camera:ViewportPointToRay(vp.X * 0.5, vp.Y * 0.5)
			rayOrigin = unitRay.Origin
			rayDir = unitRay.Direction
		else
			local mouseLoc = UserInputService:GetMouseLocation()
			local unitRay = camera:ViewportPointToRay(mouseLoc.X, mouseLoc.Y)
			rayOrigin = unitRay.Origin
			rayDir = unitRay.Direction
		end
	end

	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.FilterDescendantsInstances = { char, vfxFolder, rangeVisualsFolder }

	local rayResult = Workspace:Raycast(rayOrigin, rayDir * 320, rayParams)
	local hitTarget: Instance? = nil
	local aimPoint: Vector3

	if rayResult then
		aimPoint = rayResult.Position
		hitTarget = findRangeTargetAncestor(rayResult.Instance)
	else
		aimPoint = rayOrigin + rayDir * math.clamp(maxRangeStuds, 40, 180)
	end

	-- Forgiving proximity assist: snap to a nearby in-range RangeTarget along the aimed ray
	if not hitTarget then
		local world = Workspace:FindFirstChild("BarangayWorld")
		local rangeFolder = if world then world:FindFirstChild("OpenFiestaRange") else nil
		if rangeFolder then
			local bestScore = 5.2
			local rayUnit = if rayDir.Magnitude > 0.001 then rayDir.Unit else Vector3.new(0, 0, -1)
			for _, desc in ipairs(rangeFolder:GetDescendants()) do
				if desc:IsA("BasePart") or desc:IsA("Model") then
					local candidate = findRangeTargetAncestor(desc)
					if candidate == desc then
						local tPos = getRangeTargetPosition(candidate)
						if tPos and tPos.Z >= minAllowedZ then
							local toTarget = tPos - rayOrigin
							local proj = toTarget:Dot(rayUnit)
							if proj > 4 and proj < 300 then
								local closestOnRay = rayOrigin + rayUnit * proj
								local perpDist = (tPos - closestOnRay).Magnitude
								if perpDist < bestScore then
									bestScore = perpDist
									hitTarget = candidate
									aimPoint = tPos
								end
							end
						end
					end
				end
			end
		end
	end

	-- Hard-clamp aim target strictly to maxRangeStuds (never exceeding firingLineZ - maxRangeStuds)
	if aimPoint.Z < minAllowedZ then
		if rayDir.Z < -0.001 then
			local tClamp = (minAllowedZ - rayOrigin.Z) / rayDir.Z
			if tClamp > 0 then
				local clamped = rayOrigin + rayDir * tClamp
				aimPoint = Vector3.new(
					math.clamp(clamped.X, -halfRangeWidth, halfRangeWidth),
					math.max(GameConfig.OpenRange.BaseY + 0.6, clamped.Y),
					minAllowedZ
				)
			else
				aimPoint = Vector3.new(
					math.clamp(aimPoint.X, -halfRangeWidth, halfRangeWidth),
					math.max(GameConfig.OpenRange.BaseY + 0.6, aimPoint.Y),
					minAllowedZ
				)
			end
		else
			aimPoint = Vector3.new(
				math.clamp(aimPoint.X, -halfRangeWidth, halfRangeWidth),
				math.max(GameConfig.OpenRange.BaseY + 0.6, aimPoint.Y),
				minAllowedZ
			)
		end
		if hitTarget then
			local hitPos = getRangeTargetPosition(hitTarget)
			if not hitPos or hitPos.Z < minAllowedZ then
				hitTarget = nil
			end
		end
	end

	local throwToken = sessionToken
	local isGold = shopState.owned["GoldenTsinelas"] == true
	local targetAtFire = hitTarget
	local targetPosAtFire = aimPoint

	-- Play snappy 0.18s windup before releasing the spinning 3D Tsinelas
	task.delay(0.18, function()
		if sessionToken ~= throwToken or activeGame or inTraining then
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

		-- Reset character pose smoothly right after 0.22s release follow-through
		task.delay(0.24, function()
			if os.clock() >= rangeThrowPoseUntil then
				rangeThrowPoseUntil = 0
				resetCharacterPose(curChar)
			end
		end)

		local slipper = Instance.new("Part")
		slipper.Name = "RangeTsinelas"
		slipper.Size = Vector3.new(2.8, 0.55, 1.35)
		slipper.Color = if isGold then GameConfig.Colors.SunYellow else GameConfig.Colors.SkyBlue
		slipper.Material = Enum.Material.Neon
		slipper.Anchored = true
		slipper.CanCollide = false
		slipper.CFrame = CFrame.new(startPos)
		slipper.Parent = vfxFolder

		local att0 = Instance.new("Attachment")
		att0.Position = Vector3.new(0, 0.25, -0.6)
		att0.Parent = slipper
		local att1 = Instance.new("Attachment")
		att1.Position = Vector3.new(0, -0.25, 0.6)
		att1.Parent = slipper
		local trail = Instance.new("Trail")
		trail.Attachment0 = att0
		trail.Attachment1 = att1
		trail.Lifetime = 0.42
		trail.LightEmission = 1
		trail.WidthScale = NumberSequence.new(1, 0.08)
		trail.Color = ColorSequence.new(
			if isGold then GameConfig.Colors.SunYellow else GameConfig.Colors.SkyBlue,
			GameConfig.Colors.White
		)
		trail.Transparency = NumberSequence.new(0.05, 1)
		trail.Parent = slipper

		local flightDist = (endPos - startPos).Magnitude
		local duration = math.clamp(flightDist / 170, 0.14, 0.42)
		local arcHeight = math.clamp(flightDist * 0.09, 1.8, 10.5)
		Debris:AddItem(slipper, duration + 0.5)

		task.spawn(function()
			local elapsed = 0
			while elapsed < duration and slipper.Parent do
				local dt = RunService.RenderStepped:Wait()
				elapsed += dt
				local t = math.clamp(elapsed / duration, 0, 1)
				local arcY = math.sin(t * math.pi) * arcHeight
				local posNow = startPos:Lerp(endPos, t) + Vector3.new(0, arcY, 0)
				slipper.CFrame = CFrame.new(posNow) * CFrame.Angles(math.rad(12), elapsed * 18, 0)
			end
			if slipper.Parent then
				slipper:Destroy()
			end
			if targetAtFire and targetAtFire.Parent then
				lastRangeImpactPos = endPos
				local distFromLine = math.max(0, GameConfig.OpenRange.FiringLineZ - endPos.Z)
				RangeHit:FireServer(targetAtFire, distFromLine)
			else
				spawnBurst(
					endPos,
					5,
					{
						if isGold then GameConfig.Colors.SunYellow else GameConfig.Colors.SkyBlue,
						GameConfig.Colors.White,
					},
					12,
					0.55,
					0.55
				)
			end
		end)
	end)
end

local function stepOpenRange(dt: number, char: Model?, hrp: BasePart)
	local pos = hrp.Position
	local insideNow = (pos.Z <= -158) and (math.abs(pos.X) <= 135)

	if insideNow then
		if not inOpenRange then
			inOpenRange = true
			updateRangeMaxBar(pos.X)
		end
		local maxRangeStuds = getCurrentMaxRangeStuds()
		local distPastLine = math.max(0, GameConfig.OpenRange.FiringLineZ - pos.Z)
		local zoneDef = GameConfig.getRangeZone(distPastLine)
		local roundedMax = math.floor(maxRangeStuds + 0.5)
		if roundedMax ~= lastRangeHudDist or zoneDef.name ~= lastRangeHudZone then
			lastRangeHudDist = roundedMax
			lastRangeHudZone = zoneDef.name
			hud:setRangeHUD(true, maxRangeStuds, zoneDef.name)
			updateRangeMaxBar(pos.X)
		elseif math.abs(pos.X - lastRangeBarCenterX) > 2.5 then
			updateRangeMaxBar(pos.X)
		end

		-- Fixed Starting-Line Third-Person Camera with Smooth Zoom (10..42 studs) looking downrange (-Z)
		local camera = Workspace.CurrentCamera
		if camera then
			rangeCamActive = true
			if camera.CameraType ~= Enum.CameraType.Scriptable then
				camera.CameraType = Enum.CameraType.Scriptable
			end
			rangeZoomDist += (rangeZoomTarget - rangeZoomDist) * math.clamp(dt * 10, 0, 1)
			local zoomT = math.clamp((rangeZoomDist - RANGE_ZOOM_MIN) / (RANGE_ZOOM_MAX - RANGE_ZOOM_MIN), 0, 1)
			local halfW = GameConfig.OpenRange.Width * 0.48
			local anchorX = math.clamp(pos.X, -halfW, halfW)
			local anchorZ = math.max(pos.Z, GameConfig.OpenRange.FiringLineZ - 6)
			local baseY = GameConfig.OpenRange.BaseY
			local camHeight = 5.5 + zoomT * 11.5
			local shoulderOffsetX = 2.6 * (1 - zoomT * 0.55)
			local desiredCamPos = Vector3.new(anchorX + shoulderOffsetX, baseY + camHeight, anchorZ + rangeZoomDist)
			local lookAheadDist = 48 + zoomT * 62
			local desiredLookAt = Vector3.new(anchorX, baseY + 3.8, anchorZ - lookAheadDist)
			local desiredCF = CFrame.lookAt(desiredCamPos, desiredLookAt)
			camera.CFrame = camera.CFrame:Lerp(desiredCF, math.clamp(dt * 8, 0, 1))
			local targetFov = DEFAULT_FOV + fovPopOffset
			camera.FieldOfView += (targetFov - camera.FieldOfView) * math.clamp(dt * 10, 0, 1)
		end

		if rangeFireHeld and not isAnyModalOpen() and not UserInputService:GetFocusedTextBox() then
			triggerOpenRangeThrow()
		end
	elseif inOpenRange or rangeCamActive then
		leaveOpenRange()
	end

	-- Update deep pitcher windup (0.18s) -> explosive whip-forward follow-through (0.22s)
	local now = os.clock()
	if rangeThrowPoseUntil > 0 then
		if now < rangeThrowPoseUntil then
			local elapsed = now - rangeThrowPoseStart
			if elapsed <= 0.18 then
				local w = math.clamp(elapsed / 0.18, 0, 1)
				setFullBodyPose(buildPitcherThrowPose(true, w), 26)
			else
				local f = math.clamp((elapsed - 0.18) / 0.22, 0, 1)
				setFullBodyPose(buildPitcherThrowPose(false, f), 32)
			end
		else
			rangeThrowPoseUntil = 0
			resetCharacterPose(char)
		end
	end
end

local function launchTrainingThrow(isBonus: boolean)
	local geo = GameConfig.ZoneGeometry.TrainingCorner
	local fwdFlat = Vector3.new(activeTrainTargetPos.X - activeTrainStandPos.X, 0, activeTrainTargetPos.Z - activeTrainStandPos.Z)
	local fwdUnit = if fwdFlat.Magnitude > 0.1 then fwdFlat.Unit else Vector3.new(-1, 0, 0)
	local rightUnit = fwdUnit:Cross(Vector3.new(0, 1, 0))
	local startPos = activeTrainStandPos + fwdUnit * 1.5 + Vector3.new(0, 0.4, 0)
	local endPos = activeTrainTargetPos
		- fwdUnit * 0.5
		+ Vector3.new(0, 4.2, 0)
		+ rightUnit * (if isBonus then 0 else (math.random() - 0.5) * 2.2)

	trainThrowAnim = 1.0
	trainRepCounter += 1
	TrainPower:FireServer(isBonus)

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
		if sessionToken ~= token or not inTraining then
			return
		end
		local gain = if isBonus then geo.BonusTapGain else geo.AutoGainPerThrow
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
		end
		spawnFloatingTextCue(
			endPos,
			string.format("+%d Power", gain),
			if isBonus then GameConfig.Colors.SunYellow else GameConfig.Colors.SkyBlue
		)
	end)
end

local function exitTraining()
	if not inTraining then
		return
	end
	inTraining = false
	sessionToken += 1
	trainingCooldownUntil = os.clock() + 2.5
	trainBonusVisible = false
	fovPopOffset = 0
	clearClientVFX()

	local char, hum, hrp = getCharParts()
	resetCharacterPose(char)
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
		if activeTrainExitCF then
			hrp.CFrame = activeTrainExitCF
		else
			local padPos = GameConfig.ZoneGeometry.TrainingCorner.PadPos
			local courtCenter = GameConfig.Environment.CourtCenter
			local flatDir = Vector3.new(courtCenter.X - padPos.X, 0, courtCenter.Z - padPos.Z)
			local exitPos = padPos + (if flatDir.Magnitude > 0.1 then flatDir.Unit * 16 else Vector3.new(-16, 0, 0))
			local safePos = Vector3.new(exitPos.X, GameConfig.Plaza.FloorTopY + 3.5, exitPos.Z)
			hrp.CFrame = CFrame.lookAt(safePos, Vector3.new(courtCenter.X, safePos.Y, courtCenter.Z))
		end
	end
	activeTrainingLotId = nil
	activeTrainExitCF = nil

	local camera = Workspace.CurrentCamera
	if camera then
		camera.CameraType = Enum.CameraType.Custom
		if hum then
			camera.CameraSubject = hum
		end
		camera.FieldOfView = DEFAULT_FOV
	end

	hud:exitTrainingUI()
end

local function enterTraining(lotId: number?)
	if inTraining or activeGame or isExiting then
		return
	end
	leaveOpenRange()
	local _, hum, hrp = getCharParts()
	if not hum or not hrp then
		return
	end

	inTraining = true
	updateEquipBestVisibility(nil)
	sessionToken += 1
	trainAutoTimer = 0.25
	trainBonusTimer = 1.6
	trainBonusVisible = false
	trainThrowAnim = 0
	trainWorkoutClock = 0
	trainRepCounter = 0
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
	activeTrainingLotId = lotId
	activeTrainExitCF = nil

	if lotId then
		local lotDef = GameConfig.getResidentialLot(lotId)
		if lotDef then
			activeTrainExitCF = lotDef.homeReturnCFrame
			local world = Workspace:FindFirstChild("BarangayWorld")
			local lotsRoot = if world then world:FindFirstChild("ResidentialLots") else nil
			local myLot = if lotsRoot then lotsRoot:FindFirstChild("Lot_" .. tostring(lotId)) else nil
			local trainerModel = if myLot
				then (myLot:FindFirstChild("PlotTrainer") or myLot:FindFirstChild("PlotTrainer_" .. tostring(lotId)))
				else nil
			local trainerPad = if trainerModel
				then (trainerModel:FindFirstChild("TrainerPad") or trainerModel:FindFirstChild("EntryPad"))
				else nil
			local padPos = if trainerPad and trainerPad:IsA("BasePart")
				then trainerPad.Position
				else lotDef.trainerPos
			standPos = Vector3.new(padPos.X, GameConfig.Plaza.FloorTopY + 3, padPos.Z)

			local foundTargetPart: BasePart? = nil
			if trainerModel then
				for _, targetName in ipairs({ "TargetBoard", "TrainingTarget", "Bullseye", "Target", "Dummy", "TrainerTarget" }) do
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

	activeTrainStandPos = standPos
	activeTrainTargetPos = targetPos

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

	hud:enterTrainingUI(shopState.throwPower or 0)
end

local function stepTraining(dt: number, _char: Model?, hum: Humanoid, hrp: BasePart, camera: Camera?)
	if not inTraining then
		return
	end
	local geo = GameConfig.ZoneGeometry.TrainingCorner
	local now = os.clock()
	trainWorkoutClock += dt

	trainAutoTimer -= dt
	if trainAutoTimer <= 0 then
		trainAutoTimer = geo.AutoIntervalSeconds
		launchTrainingThrow(false)
	end

	if trainBonusVisible and now >= trainBonusHideAt then
		trainBonusVisible = false
		hud:setTrainingBonusVisible(false)
	elseif not trainBonusVisible then
		trainBonusTimer -= dt
		if trainBonusTimer <= 0 then
			trainBonusVisible = true
			trainBonusHideAt = now + 2.4
			trainBonusTimer = 2.6 + math.random() * 1.4
			local rx = 0.34 + math.random() * 0.36
			local ry = 0.28 + math.random() * 0.24
			hud:setTrainingBonusVisible(true, rx, ry)
		end
	end

	-- Continuous rhythmic exaggerated workout reps: cycles Rapid Power Throws -> Heavy Overhead Swings -> Squat-Jumps!
	local repStyle = (math.floor(trainRepCounter / 3) % 3) + 1
	local hopOffsetY = 0
	if trainThrowAnim > 0 then
		trainThrowAnim = math.max(0, trainThrowAnim - dt * 2.5)
	end

	if repStyle == 1 then
		-- Style 1: Rapid Power Throws (deep pitcher windup -> explosive whip follow-through + small hop)
		if trainThrowAnim > 0.52 then
			local w = math.clamp((1 - trainThrowAnim) / 0.48, 0, 1)
			setFullBodyPose(buildPitcherThrowPose(true, w), 24)
		elseif trainThrowAnim > 0 then
			local f = math.clamp((0.52 - trainThrowAnim) / 0.52, 0, 1)
			hopOffsetY = math.sin(f * math.pi) * 0.9
			setFullBodyPose(buildPitcherThrowPose(false, f), 28)
		else
			local bob = math.sin(trainWorkoutClock * 9)
			setFullBodyPose({
				waist = Vector3.new(math.rad(-10), math.rad(-18 + bob * 8), 0),
				rightShoulder = Vector3.new(math.rad(-35 + bob * 18), 0, math.rad(-20)),
				leftShoulder = Vector3.new(math.rad(55 - bob * 12), 0, math.rad(16)),
				rightHip = Vector3.new(math.rad(18), 0, 0),
				leftHip = Vector3.new(math.rad(24), 0, 0),
				rightKnee = Vector3.new(math.rad(-26), 0, 0),
				leftKnee = Vector3.new(math.rad(-30), 0, 0),
			}, 16)
		end
	elseif repStyle == 2 then
		-- Style 2: Heavy Overhead Swings (both arms hoist high overhead -> explosive power slam down!)
		local cycle = (trainWorkoutClock * 1.45) % 1
		if cycle < 0.48 then
			local u = cycle / 0.48
			setFullBodyPose({
				waist = Vector3.new(math.rad(22 * u), math.rad(-22 * u), 0),
				neck = Vector3.new(math.rad(14 * u), 0, 0),
				rightShoulder = Vector3.new(math.rad(40 + 130 * u), math.rad(14 * u), math.rad(-14)),
				leftShoulder = Vector3.new(math.rad(40 + 130 * u), math.rad(-14 * u), math.rad(14)),
				rightHip = Vector3.new(math.rad(16 * (1 - u)), 0, 0),
				leftHip = Vector3.new(math.rad(16 * (1 - u)), 0, 0),
				rightKnee = Vector3.new(math.rad(-20 * (1 - u)), 0, 0),
				leftKnee = Vector3.new(math.rad(-20 * (1 - u)), 0, 0),
			}, 22)
		else
			local d = math.clamp((cycle - 0.48) / 0.52, 0, 1)
			local slam = 1 - (1 - d) * (1 - d) * (1 - d)
			setFullBodyPose({
				waist = Vector3.new(math.rad(22 - 58 * slam), math.rad(-22 + 52 * slam), 0),
				neck = Vector3.new(math.rad(14 - 24 * slam), 0, 0),
				rightShoulder = Vector3.new(math.rad(170 - 150 * slam), math.rad(14), math.rad(-14 - 16 * slam)),
				leftShoulder = Vector3.new(math.rad(170 - 150 * slam), math.rad(-14), math.rad(14 + 16 * slam)),
				rightHip = Vector3.new(math.rad(52 * slam), 0, 0),
				leftHip = Vector3.new(math.rad(52 * slam), 0, 0),
				rightKnee = Vector3.new(math.rad(-68 * slam), 0, 0),
				leftKnee = Vector3.new(math.rad(-68 * slam), 0, 0),
			}, 28)
		end
	else
		-- Style 3: Explosive Squat-Jumps (deep crouch -> high mid-air star-jump -> landing!)
		local cycle = (trainWorkoutClock * 1.35) % 1
		if cycle < 0.42 then
			local c = math.sin((cycle / 0.42) * math.pi * 0.5)
			setFullBodyPose({
				waist = Vector3.new(math.rad(-28 * c), 0, 0),
				neck = Vector3.new(math.rad(18 * c), 0, 0),
				rightShoulder = Vector3.new(math.rad(-62 * c), 0, math.rad(-18 * c)),
				leftShoulder = Vector3.new(math.rad(-62 * c), 0, math.rad(18 * c)),
				rightHip = Vector3.new(math.rad(76 * c), 0, 0),
				leftHip = Vector3.new(math.rad(76 * c), 0, 0),
				rightKnee = Vector3.new(math.rad(-96 * c), 0, 0),
				leftKnee = Vector3.new(math.rad(-96 * c), 0, 0),
			}, 22)
		elseif cycle < 0.84 then
			local j = (cycle - 0.42) / 0.42
			hopOffsetY = math.sin(j * math.pi) * 2.4
			setFullBodyPose({
				waist = Vector3.new(math.rad(10), 0, 0),
				neck = Vector3.new(math.rad(12), 0, 0),
				rightShoulder = Vector3.new(math.rad(158), 0, math.rad(-42)),
				leftShoulder = Vector3.new(math.rad(158), 0, math.rad(42)),
				rightHip = Vector3.new(math.rad(68), 0, math.rad(-14)),
				leftHip = Vector3.new(math.rad(68), 0, math.rad(14)),
				rightKnee = Vector3.new(math.rad(-88), 0, 0),
				leftKnee = Vector3.new(math.rad(-88), 0, 0),
			}, 26)
		else
			setFullBodyPose({
				waist = Vector3.new(math.rad(-14), 0, 0),
				rightShoulder = Vector3.new(math.rad(20), 0, math.rad(-24)),
				leftShoulder = Vector3.new(math.rad(20), 0, math.rad(24)),
				rightHip = Vector3.new(math.rad(34), 0, 0),
				leftHip = Vector3.new(math.rad(34), 0, 0),
				rightKnee = Vector3.new(math.rad(-42), 0, 0),
				leftKnee = Vector3.new(math.rad(-42), 0, 0),
			}, 22)
		end
	end

	local standPos = activeTrainStandPos + Vector3.new(0, hopOffsetY, 0)
	local lookFlat = Vector3.new(activeTrainTargetPos.X, standPos.Y, activeTrainTargetPos.Z)
	hrp.CFrame = CFrame.lookAt(standPos, lookFlat)

	ensureThirdPersonCamera(camera, hum, Vector3.new(1.8, 1.8, 0), dt)
end

local function enterMinigame(id: MinigameId)
	if isExiting or activeGame then
		return
	end
	leaveOpenRange()
	if inTraining then
		exitTraining()
	end
	local _, hum, hrp = getCharParts()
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
		paloHeight = 0
		paloVel = 0
		paloWins = 0
		paloCelebrating = false
		paloClimbPhase = 0
		paloClimbTargetPhase = 0
		local pole = verifiedPaloPole
		local base = if pole
			then Vector3.new(pole.Position.X, pole.Position.Y - pole.Size.X * 0.5, pole.Position.Z)
			else GameConfig.ZoneGeometry.PaloSebo.PoleBasePos
		hrp.CFrame = CFrame.lookAt(base + Vector3.new(0, 3.2, 1.65), base + Vector3.new(0, 3.2, 0))
		frameInitialThirdPersonCamera(
			camera,
			hum,
			Vector3.new(2.2, 2.0, 0),
			CFrame.lookAt(base + Vector3.new(10, 8, 14), base + Vector3.new(0, 6, 0))
		)
	elseif id == "TumbangPreso" then
		tumbangStage = "Aim"
		tumbangClock = 0
		tumbangWindupT = 0
		tumbangReleaseClock = 0
		tumbangAim01 = 0.5
		tumbangManualAim = false
		tumbangPower01 = 0.5
		tumbangStreak = 0
		activeThrowLine = GameConfig.getUnlockedThrowLine(shopState.throwPower or 0)
		updateThrowLineVisuals()
		resetTinCanTransform()

		local geo = GameConfig.ZoneGeometry.TumbangPreso
		local lineX = activeThrowLine.throwLineX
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
		tumbangArrow = arrow
	elseif id == "LuksongTinik" then
		luksongRound = 1
		luksongX = GameConfig.ZoneGeometry.LuksongTinik.LaneStartX
		luksongY = 0
		luksongVy = 0
		luksongJumped = false
		luksongClearedThisRun = false
		luksongPaused = false
		luksongClipped = false
		luksongKnockVx = 0
		luksongSpin = 0
		luksongSprintClock = 0
		luksongLandedUntil = 0
		updateLuksongBarHeight()
		local geo = GameConfig.ZoneGeometry.LuksongTinik
		hrp.CFrame = CFrame.lookAt(
			Vector3.new(luksongX, GameConfig.Plaza.FloorTopY + 3, 0),
			Vector3.new(geo.LaneEndX, GameConfig.Plaza.FloorTopY + 3, 0)
		)
		frameInitialThirdPersonCamera(
			camera,
			hum,
			Vector3.new(0, 2.2, 2.5),
			CFrame.lookAt(Vector3.new(geo.LaneStartX + 10, 10, 18), Vector3.new(geo.BarX, 5, 0))
		)
	elseif id == "HampasPalayok" then
		palayokClock = 0
		palayokStreak = 0
		palayokAngle = 0
		palayokAimAngle = 0
		palayokCooldown = 0
		palayokSwingAnim = 0
		updatePalayokVisual(0, true)

		local geo = GameConfig.ZoneGeometry.HampasPalayok
		hrp.CFrame = CFrame.lookAt(geo.PlayerPos, geo.ArchCenterPos + Vector3.new(0, 5, 0))
		frameInitialThirdPersonCamera(
			camera,
			hum,
			Vector3.new(1.5, 2.2, 0),
			CFrame.lookAt(geo.PlayerPos + Vector3.new(2.5, 5.5, -13), geo.ArchCenterPos + Vector3.new(0, 7.5, 0))
		)

		local stick = Instance.new("Part")
		stick.Name = "PatpatStick"
		stick.Size = Vector3.new(0.45, 0.45, 7.2)
		stick.Color = GameConfig.Colors.WarmWood
		stick.Material = Enum.Material.Wood
		stick.Anchored = true
		stick.CanCollide = false
		stick.Parent = vfxFolder
		palayokStick = stick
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
		if paloCelebrating then
			return
		end
		local pole = getWorldBoothPart("PaloSebo", "BambooPole")
		if not pole then
			warn("[FiestaController] Palo Sebo BambooPole missing during climb; exiting cleanly.")
			exitMinigame()
			return
		end
		paloVel = math.min(paloVel + 12.5, 22)
		paloHeight += 2.25
		paloHandToggle = not paloHandToggle
		paloClimbSway = if paloHandToggle then 1 else -1
		paloClimbTargetPhase += math.pi
		triggerFovPop(3.2)
		local poleBase = Vector3.new(pole.Position.X, pole.Position.Y - pole.Size.X * 0.5, pole.Position.Z)
		local sparkOrigin = poleBase + Vector3.new(0, 3.0 + paloHeight, 1.0)
		spawnBurst(sparkOrigin, 6, { GameConfig.Colors.SunYellow, Color3.fromRGB(255, 148, 36), GameConfig.Colors.White }, 11)
	elseif activeGame == "TumbangPreso" then
		if tumbangStage == "Aim" then
			tumbangStage = "Power"
			tumbangClock = 0
		elseif tumbangStage == "Power" then
			-- Stage 1: 0.2s backward arm windup + torso twist before releasing the tsinelas
			tumbangStage = "Windup"
			tumbangWindupT = 0
			if tumbangArrow then
				tumbangArrow.Transparency = 1
			end
		end
	elseif activeGame == "LuksongTinik" then
		if luksongPaused or luksongJumped then
			return
		end
		luksongJumped = true
		triggerFovPop(5.0)
		local geo = GameConfig.ZoneGeometry.LuksongTinik
		local distToBar = luksongX - geo.BarX -- positive when approaching bar
		-- Generous forgiving jump window (~2 to 13 studs before bar)
		local accuracy = 1.0 - math.clamp(math.abs(distToBar - 6.5) / 11.5, 0, 0.4)
		local neededHeight = geo.BaseBarHeight + (luksongRound - 1) * geo.BarRisePerRound + 4.0
		local targetPeak = neededHeight * (0.95 + accuracy * 0.45)
		luksongVy = math.sqrt(2 * 50 * targetPeak)
		spawnAirRing(Vector3.new(luksongX, GameConfig.Plaza.FloorTopY + 1.2, geo.LaneZ), GameConfig.Colors.SunYellow, 2.0, 9.0)
	elseif activeGame == "HampasPalayok" then
		if palayokCooldown > 0 then
			return
		end
		palayokCooldown = 1.15
		palayokSwingAnim = 1.0
		triggerFovPop(4.5)

		local geo = GameConfig.ZoneGeometry.HampasPalayok
		local pivot = geo.ArchCenterPos + Vector3.new(0, geo.ArchHeight, 0)
		local potPos = pivot + Vector3.new(math.sin(palayokAngle) * geo.RopeLength, -math.cos(palayokAngle) * geo.RopeLength, 0)

		-- Exaggerated bamboo swing wind burst
		spawnBurst(geo.PlayerPos + Vector3.new(0, 2.2, 3.8), 6, { GameConfig.Colors.Cream, GameConfig.Colors.SunYellow }, 14)

		-- Wide, forgiving sweet spot with ~60ms local hit-stop + 0.35s ground shockwave + 18 clay/confetti chunks
		if math.abs(palayokAngle - palayokAimAngle) <= 0.34 then
			palayokStreak += 1
			palayokHitStopUntil = os.clock() + 0.06 -- Brief ~60ms local hit-stop for snappy impact
			triggerFovPop(9.5)
			updatePalayokVisual(palayokAngle, false)
			local groundPos = Vector3.new(potPos.X, GameConfig.Plaza.FloorTopY + 0.4, potPos.Z)
			spawnAirRing(groundPos, GameConfig.Colors.SunYellow, 3.0, 18.0, 0.35)
			spawnAirRing(potPos, GameConfig.Colors.FiestaRed, 2.2, 13.0, 0.35)
			spawnBurst(potPos, 18, {
				Color3.fromRGB(214, 108, 52),
				GameConfig.Colors.SunYellow,
				GameConfig.Colors.FiestaRed,
				GameConfig.Colors.SkyBlue,
				GameConfig.Colors.LeafGreen,
			}, 28, 1.15, 1.35)

			local reward = GameConfig.Minigames.HampasPalayok.baseReward + (palayokStreak - 1) * 14
			awardPlayerBarya("HampasPalayok", reward, "SMASH! x" .. tostring(palayokStreak), palayokStreak, potPos)
		else
			palayokStreak = 0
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

	local poleHeight = pole.Size.X
	local poleBase = Vector3.new(pole.Position.X, pole.Position.Y - poleHeight * 0.5, pole.Position.Z)
	local topHeight = poleHeight - 3.0

	if not paloCelebrating then
		local greaseSlide = 1.9 + (paloHeight / topHeight) * 2.8
		paloVel = math.max(paloVel - 20 * dt, -greaseSlide)
		paloHeight = math.clamp(paloHeight + paloVel * dt, 0, topHeight)

		if paloHeight >= topHeight then
			paloCelebrating = true
			paloWins += 1
			paloSummitFreezeUntil = os.clock() + 0.7 -- Readable 1-arm summit flag freeze before bounce
			triggerFovPop(10.0)
			local summitPos = poleBase + Vector3.new(0, poleHeight, 0)
			spawnAirRing(summitPos, GameConfig.Colors.SunYellow, 2.5, 16.0)
			spawnBurst(summitPos, 28, {
				GameConfig.Colors.FiestaRed,
				GameConfig.Colors.SunYellow,
				GameConfig.Colors.SkyBlue,
				GameConfig.Colors.LeafGreen,
				GameConfig.Rarities.Mythic.color,
			}, 30)
			awardPlayerBarya("PaloSebo", GameConfig.Minigames.PaloSebo.baseReward + (paloWins - 1) * 10, "SUMMIT REACHED!", paloWins, summitPos)

			local token = sessionToken
			task.delay(1.4, function()
				if sessionToken ~= token or activeGame ~= "PaloSebo" then
					return
				end
				paloHeight = 0
				paloVel = 0
				paloCelebrating = false
				triggerFovPop(-4.0)
			end)
		end
	end

	-- Exaggerated alternating arm-reach & knee-drive climbing cycle + side-to-side torso sway,
	-- or summit grab freeze -> two-arms-up victory cheer at the summit!
	local victoryBounce = 0
	if paloCelebrating then
		if os.clock() < paloSummitFreezeUntil then
			setFullBodyPose({
				waist = Vector3.new(math.rad(10), math.rad(-14), math.rad(-12)),
				neck = Vector3.new(math.rad(22), 0, 0),
				rightShoulder = Vector3.new(math.rad(170), 0, math.rad(-18)),
				leftShoulder = Vector3.new(math.rad(92), 0, math.rad(18)),
				rightHip = Vector3.new(math.rad(34), 0, 0),
				leftHip = Vector3.new(math.rad(56), 0, 0),
				rightKnee = Vector3.new(math.rad(-44), 0, 0),
				leftKnee = Vector3.new(math.rad(-72), 0, 0),
			}, 26)
		else
			local cheerClock = os.clock() * 14
			victoryBounce = math.abs(math.sin(cheerClock)) * 1.25
			local wave = math.sin(cheerClock)
			setFullBodyPose({
				waist = Vector3.new(math.rad(14), math.rad(wave * 10), math.rad(wave * 10)),
				neck = Vector3.new(math.rad(16), 0, 0),
				rightShoulder = Vector3.new(math.rad(168), 0, math.rad(-28 - wave * 18)),
				leftShoulder = Vector3.new(math.rad(168), 0, math.rad(28 + wave * 18)),
				rightHip = Vector3.new(math.rad(24), 0, math.rad(-10)),
				leftHip = Vector3.new(math.rad(24), 0, math.rad(10)),
				rightKnee = Vector3.new(math.rad(-32), 0, 0),
				leftKnee = Vector3.new(math.rad(-32), 0, 0),
			}, 24)
		end
	else
		paloClimbSway *= math.max(0, 1 - dt * 5)
		paloClimbPhase += (paloClimbTargetPhase - paloClimbPhase) * math.clamp(dt * 18, 0, 1)
		local cycle = math.sin(paloClimbPhase + math.pi * 0.5) -- alternates cleanly between +1 (RightArm/LeftKnee) and -1 (LeftArm/RightKnee)
		local rightReach01 = 0.5 + 0.5 * cycle
		local leftReach01 = 1 - rightReach01
		setFullBodyPose({
			waist = Vector3.new(math.rad(-10), math.rad(cycle * 18), math.rad(cycle * 18)),
			neck = Vector3.new(math.rad(28), 0, math.rad(-cycle * 8)),
			rightShoulder = Vector3.new(math.rad(52 + 116 * rightReach01), 0, math.rad(-12 - 14 * rightReach01)),
			leftShoulder = Vector3.new(math.rad(52 + 116 * leftReach01), 0, math.rad(12 + 14 * leftReach01)),
			-- Alternating knee-drive: RightArm high / LeftKnee up -> LeftArm high / RightKnee up!
			leftHip = Vector3.new(math.rad(-16 + 104 * rightReach01), 0, math.rad(12 * rightReach01)),
			leftKnee = Vector3.new(math.rad(-16 - 84 * rightReach01), 0, 0),
			rightHip = Vector3.new(math.rad(-16 + 104 * leftReach01), 0, math.rad(-12 * leftReach01)),
			rightKnee = Vector3.new(math.rad(-16 - 84 * leftReach01), 0, 0),
		}, 26)
	end

	local charPos = poleBase + Vector3.new(0, 3.0 + paloHeight + victoryBounce, 1.65)
	hrp.CFrame = CFrame.lookAt(charPos, poleBase + Vector3.new(0, 3.0 + paloHeight + victoryBounce, 0))

	local desiredOffset = Vector3.new(2.2, 2.0 + math.min(paloHeight * 0.04, 1.4), 0)
	ensureThirdPersonCamera(camera, hum, desiredOffset, dt)

	hud:updateMinigameMeter({
		label = "POLE HEIGHT",
		value01 = paloHeight / topHeight,
		showNeedle = false,
		scoreText = "Summits: " .. tostring(paloWins),
		actionText = if paloCelebrating then "FIESTA WIN!" else "CLIMB! [SPACE]",
	})
end

local function stepTumbangPreso(dt: number, char: Model?, hum: Humanoid, hrp: BasePart, camera: Camera?)
	local geo = GameConfig.ZoneGeometry.TumbangPreso
	local lineX = activeThrowLine.throwLineX
	local distToCan = geo.CanBasePos.X - lineX
	tumbangClock += dt

	if tumbangCanTumbling then
		local can = getWorldBoothPart("TumbangPreso", "TinCan")
		if can then
			tumbangCanVel += Vector3.new(0, -45 * dt, 0)
			tumbangCanPos += tumbangCanVel * dt
			if tumbangCanPos.Y < 3.0 then
				tumbangCanPos = Vector3.new(tumbangCanPos.X, 3.0, tumbangCanPos.Z)
				tumbangCanVel = Vector3.new(tumbangCanVel.X * 0.7, math.abs(tumbangCanVel.Y) * 0.35, tumbangCanVel.Z * 0.7)
			end
			tumbangCanRot += Vector3.new(9, 6, 11) * dt
			can.CFrame = CFrame.new(tumbangCanPos) * CFrame.Angles(tumbangCanRot.X, tumbangCanRot.Y, tumbangCanRot.Z)
		end
	end

	local shiftLocked = isShiftLockActive()
	local steer = getHorizontalSteerInput()
	local lineBadge = string.format("%s (%.1fx)", activeThrowLine.name, activeThrowLine.multiplier)

	if tumbangStage == "Aim" then
		if shiftLocked and camera then
			local look = camera.CFrame.LookVector
			if look.X > 0.15 then
				local lateralZ = math.clamp((look.Z / look.X) * distToCan, -8, 8)
				tumbangAim01 = math.clamp(0.5 + lateralZ / 16, 0, 1)
			end
		elseif steer ~= 0 then
			tumbangManualAim = true
			tumbangAim01 = math.clamp(tumbangAim01 + steer * dt * 0.85, 0, 1)
		elseif not tumbangManualAim then
			tumbangAim01 = 0.5 + 0.5 * math.sin(tumbangClock * 2.8)
		end

		local lateralZ = (tumbangAim01 - 0.5) * 16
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

		if tumbangArrow then
			tumbangArrow.Transparency = 0
			local origin = Vector3.new(lineX + 2.5, 4.2, 0)
			local target = Vector3.new(geo.CanBasePos.X, 4.2, lateralZ)
			tumbangArrow.CFrame = CFrame.lookAt(origin, target)
		end
		hud:updateMinigameMeter({
			label = if shiftLocked then "SHIFT-LOCK • " .. lineBadge else lineBadge,
			value01 = tumbangAim01,
			showNeedle = true,
			sweetSpotStart = 0.28,
			sweetSpotEnd = 0.72,
			scoreText = "Streak: " .. tostring(tumbangStreak),
			actionText = "LOCK AIM! [SPACE]",
		})
	elseif tumbangStage == "Power" then
		if shiftLocked and camera then
			local look = camera.CFrame.LookVector
			if look.X > 0.15 then
				local lateralZ = math.clamp((look.Z / look.X) * distToCan, -8, 8)
				tumbangAim01 = math.clamp(0.5 + lateralZ / 16, 0, 1)
			end
		elseif steer ~= 0 then
			tumbangAim01 = math.clamp(tumbangAim01 + steer * dt * 0.65, 0, 1)
		end

		local lateralZ = (tumbangAim01 - 0.5) * 16
		local playerStandPos = Vector3.new(lineX - 2, 5, 0)
		hrp.CFrame = hrp.CFrame:Lerp(
			CFrame.lookAt(playerStandPos, Vector3.new(geo.CanBasePos.X, 5, lateralZ)),
			math.clamp(dt * 12, 0, 1)
		)
		local pCoil = tumbangPower01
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

		if tumbangArrow then
			tumbangArrow.Transparency = 0
			tumbangArrow.CFrame = CFrame.lookAt(
				Vector3.new(lineX + 2.5, 4.2, 0),
				Vector3.new(geo.CanBasePos.X, 4.2, lateralZ)
			)
		end

		tumbangPower01 = 0.5 - 0.5 * math.cos(tumbangClock * 3.2)
		hud:updateMinigameMeter({
			label = "THROW POWER • " .. lineBadge,
			value01 = tumbangPower01,
			showNeedle = true,
			sweetSpotStart = 0.28,
			sweetSpotEnd = 0.82,
			scoreText = "Streak: " .. tostring(tumbangStreak),
			actionText = "THROW TSINELAS! [SPACE]",
		})
	elseif tumbangStage == "Windup" then
		-- 0.20s deep pitcher windup (arm cocked far back behind head, left arm pointing forward, 45° twist, front leg lifted)
		tumbangWindupT += dt
		local w = math.clamp(tumbangWindupT / 0.2, 0, 1)
		setFullBodyPose(buildPitcherThrowPose(true, w), 28)
		if tumbangWindupT >= 0.2 then
			tumbangStage = "Flying"
			tumbangFlightT = 0
			tumbangReleaseClock = 0
			triggerFovPop(5.5)

			local lateralZ = (tumbangAim01 - 0.5) * 12
			local distX = (distToCan - 7) + tumbangPower01 * 14 -- Scales cleanly with unlocked throw line!
			tumbangStartPos = Vector3.new(lineX, 5.2, 0)
			tumbangEndPos = Vector3.new(lineX + distX, 2.5, lateralZ)

			local isGold = shopState.owned["GoldenTsinelas"] == true
			local slipper = Instance.new("Part")
			slipper.Name = "FlyingTsinelas"
			slipper.Size = Vector3.new(3.2, 0.6, 1.5)
			slipper.Color = if isGold then GameConfig.Colors.SunYellow else GameConfig.Colors.SkyBlue
			slipper.Material = Enum.Material.Neon
			slipper.Anchored = true
			slipper.CanCollide = false
			slipper.CFrame = CFrame.new(tumbangStartPos)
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

			tumbangSlipper = slipper
		end
	elseif tumbangStage == "Flying" then
		tumbangFlightT += dt * 1.9
		tumbangReleaseClock += dt
		local t = math.clamp(tumbangFlightT, 0, 1)
		-- Explosive 0.22s whip-forward follow-through + torso lean + jump-hop on release!
		local release01 = math.clamp(tumbangReleaseClock / 0.22, 0, 1)
		setFullBodyPose(buildPitcherThrowPose(false, release01), 32)
		local hopY = if tumbangReleaseClock <= 0.22 then math.sin(release01 * math.pi) * 1.45 else 0
		local lateralZ = (tumbangAim01 - 0.5) * 16
		local hopStandPos = Vector3.new(lineX - 2, 5 + hopY, 0)
		hrp.CFrame = CFrame.lookAt(hopStandPos, Vector3.new(geo.CanBasePos.X, 5 + hopY, lateralZ))
		local arcY = math.sin(t * math.pi) * 6.5
		local pos = tumbangStartPos:Lerp(tumbangEndPos, t) + Vector3.new(0, arcY, 0)
		if tumbangSlipper then
			tumbangSlipper.CFrame = CFrame.new(pos) * CFrame.Angles(0, tumbangFlightT * 14, 0)
		end

		if tumbangFlightT >= 1 then
			tumbangStage = "Resetting"
			local canCenter = geo.CanBasePos + Vector3.new(0, 1.5, 0)
			local dx = tumbangEndPos.X - canCenter.X
			local dz = tumbangEndPos.Z - canCenter.Z
			local hitDist = math.sqrt(dx * dx + dz * dz)

			local token = sessionToken
			if hitDist <= 7.2 then
				tumbangStreak += 1
				triggerFovPop(9.5)
				tumbangCanTumbling = true
				tumbangCanPos = canCenter
				tumbangCanVel = Vector3.new(30, 24, (tumbangAim01 - 0.5) * 18)
				tumbangCanRot = Vector3.zero
				-- Stage 2: radial impact burst first, then separated rising "+Php X" 0.16s later
				spawnAirRing(canCenter, GameConfig.Colors.SkyBlue, 2.2, 13.5, 0.42)
				local hitBurstCount = if tumbangStreak >= 3 then 18 else 12
				spawnBurst(canCenter, hitBurstCount, { GameConfig.Colors.SunYellow, GameConfig.Colors.SkyBlue, GameConfig.Colors.White }, 24, 1.0, 1.3)

				local basePay = GameConfig.Minigames.TumbangPreso.baseReward + (tumbangStreak - 1) * 8
				local multipliedPay = math.floor(basePay * activeThrowLine.multiplier + 0.5)
				local streakNow = tumbangStreak
				task.delay(0.16, function()
					if sessionToken ~= token or activeGame ~= "TumbangPreso" then
						return
					end
					awardPlayerBarya("TumbangPreso", multipliedPay, "CAN HIT! x" .. tostring(streakNow), streakNow, canCenter)
				end)
			else
				tumbangStreak = 0
				hud:showToast("MISSED THE CAN! TRY AGAIN!", GameConfig.Colors.FiestaRed)
			end

			task.delay(1.05, function()
				if sessionToken ~= token or activeGame ~= "TumbangPreso" then
					return
				end
				if tumbangSlipper then
					tumbangSlipper:Destroy()
					tumbangSlipper = nil
				end
				resetTinCanTransform()
				tumbangStage = "Aim"
				tumbangManualAim = false
				tumbangClock = 0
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
	local barHeight = geo.BaseBarHeight + (luksongRound - 1) * geo.BarRisePerRound
	luksongSprintClock += dt

	if luksongClipped then
		-- Knockback bounce + comic spin in 3D when clipping the Tinik hurdle!
		luksongX += luksongKnockVx * dt
		luksongKnockVx *= math.max(0, 1 - dt * 3.2)
		luksongVy -= 56 * dt
		luksongY = math.max(0, luksongY + luksongVy * dt)
		luksongSpin += dt * 11.5
	elseif not luksongPaused then
		local runSpeed = 16.5 + math.min(luksongRound * 1.35, 10)
		local prevX = luksongX
		luksongX -= runSpeed * dt

		if luksongJumped then
			local prevY = luksongY
			luksongVy -= 50 * dt
			luksongY += luksongVy * dt
			if luksongY <= 0 then
				luksongY = 0
				luksongVy = 0
				if prevY > 0.1 then
					luksongLandedUntil = os.clock() + 0.55
				end
			end
		end

		-- Check crossing the 3D Tinik hurdle at geo.BarX (forgiving clearance!)
		if prevX > geo.BarX and luksongX <= geo.BarX then
			if luksongY >= barHeight - 1.35 then
				luksongClearedThisRun = true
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
				local clearPos = Vector3.new(geo.BarX, GameConfig.Plaza.FloorTopY + barHeight, 0)
				spawnAirRing(clearPos, GameConfig.Colors.LeafGreen, 2.5, 14.0)
				spawnBurst(clearPos, 20, {
					GameConfig.Colors.LeafGreen,
					GameConfig.Colors.SunYellow,
					GameConfig.Colors.SkyBlue,
					GameConfig.Colors.FiestaRed,
				}, 22)
				local reward = GameConfig.Minigames.LuksongTinik.baseReward + luksongRound * 15
				awardPlayerBarya("LuksongTinik", reward, "ROUND " .. tostring(luksongRound) .. " CLEARED!", luksongRound, clearPos)
			else
				luksongPaused = true
				luksongClipped = true
				luksongKnockVx = 24
				luksongVy = 18
				luksongSpin = 0
				luksongRound = 1
				triggerFovPop(-5.0)
				spawnBurst(Vector3.new(geo.BarX, GameConfig.Plaza.FloorTopY + barHeight * 0.6, 0), 10, {
					GameConfig.Colors.FiestaRed,
					GameConfig.Colors.SunYellow,
				}, 18)
				hud:showToast("BONK! CLIPPED THE TINIK!", GameConfig.Colors.FiestaRed)
				local token = sessionToken
				task.delay(1.05, function()
					if sessionToken ~= token or activeGame ~= "LuksongTinik" then
						return
					end
					luksongX = geo.LaneStartX
					luksongY = 0
					luksongVy = 0
					luksongJumped = false
					luksongClearedThisRun = false
					luksongPaused = false
					luksongClipped = false
					luksongKnockVx = 0
					luksongSpin = 0
					updateLuksongBarHeight()
					triggerFovPop(-2.5)
				end)
			end
		end

		-- End of lane -> advance to next taller round!
		if luksongX <= geo.LaneEndX and not luksongPaused then
			luksongPaused = true
			if luksongClearedThisRun then
				luksongRound += 1
			end
			local token = sessionToken
			task.delay(0.45, function()
				if sessionToken ~= token or activeGame ~= "LuksongTinik" then
					return
				end
				luksongX = geo.LaneStartX
				luksongY = 0
				luksongVy = 0
				luksongJumped = false
				luksongClearedThisRun = false
				luksongPaused = false
				luksongClipped = false
				luksongKnockVx = 0
				luksongSpin = 0
				updateLuksongBarHeight()
				triggerFovPop(-2.5)
			end)
		end
	end

	-- 3D approach sprint, deep spring-loaded crouch, high flying hurdle tuck, or triumphant landing pose!
	local sprintBob = if (not luksongJumped and not luksongPaused and not luksongClipped)
		then math.abs(math.sin(luksongSprintClock * 14)) * 0.45
		else 0
	local pos = Vector3.new(luksongX, GameConfig.Plaza.FloorTopY + 3.0 + luksongY + sprintBob, geo.LaneZ)
	local baseCF = CFrame.lookAt(pos, Vector3.new(geo.LaneEndX - 10, pos.Y, geo.LaneZ))
	if luksongClipped then
		hrp.CFrame = baseCF * CFrame.Angles(math.rad(28), luksongSpin, math.rad(16))
		local flail = math.sin(luksongSpin * 2)
		setFullBodyPose({
			waist = Vector3.new(math.rad(20), math.rad(flail * 25), math.rad(flail * 22)),
			rightShoulder = Vector3.new(math.rad(145), 0, math.rad(-48)),
			leftShoulder = Vector3.new(math.rad(145), 0, math.rad(48)),
			rightHip = Vector3.new(math.rad(45 * flail), 0, 0),
			leftHip = Vector3.new(math.rad(-45 * flail), 0, 0),
			rightKnee = Vector3.new(math.rad(-65), 0, 0),
			leftKnee = Vector3.new(math.rad(-65), 0, 0),
		}, 26)
	elseif luksongJumped and luksongY > 0.15 then
		local airPitch = math.clamp(luksongVy * 0.015, -0.32, 0.36)
		hrp.CFrame = baseCF * CFrame.Angles(airPitch, 0, 0)
		-- High flying hurdle tuck: knees tucked tightly up to chest, arms flung wide in mid-air!
		setFullBodyPose({
			waist = Vector3.new(math.rad(-22), 0, 0),
			neck = Vector3.new(math.rad(18), 0, 0),
			rightShoulder = Vector3.new(math.rad(105), 0, math.rad(-66)),
			leftShoulder = Vector3.new(math.rad(105), 0, math.rad(66)),
			rightHip = Vector3.new(math.rad(110), 0, math.rad(-10)),
			leftHip = Vector3.new(math.rad(110), 0, math.rad(10)),
			rightKnee = Vector3.new(math.rad(-122), 0, 0),
			leftKnee = Vector3.new(math.rad(-122), 0, 0),
		}, 26)
	elseif (luksongJumped and luksongY <= 0.15) or os.clock() < luksongLandedUntil then
		hrp.CFrame = baseCF
		-- Triumphant landing pose!
		setFullBodyPose({
			waist = Vector3.new(math.rad(14), 0, 0),
			neck = Vector3.new(math.rad(12), 0, 0),
			rightShoulder = Vector3.new(math.rad(158), 0, math.rad(-34)),
			leftShoulder = Vector3.new(math.rad(158), 0, math.rad(34)),
			rightHip = Vector3.new(math.rad(24), 0, math.rad(-12)),
			leftHip = Vector3.new(math.rad(24), 0, math.rad(12)),
			rightKnee = Vector3.new(math.rad(-30), 0, 0),
			leftKnee = Vector3.new(math.rad(-30), 0, 0),
		}, 24)
	else
		hrp.CFrame = baseCF * CFrame.Angles(math.rad(-10), 0, 0)
		-- Deep spring-loaded crouch right as the runner enters the takeoff zone!
		local distToBar = luksongX - geo.BarX
		if distToBar > 0 and distToBar <= 12 then
			setFullBodyPose({
				waist = Vector3.new(math.rad(-30), 0, 0),
				neck = Vector3.new(math.rad(24), 0, 0),
				rightShoulder = Vector3.new(math.rad(-74), 0, math.rad(-20)),
				leftShoulder = Vector3.new(math.rad(-74), 0, math.rad(20)),
				rightHip = Vector3.new(math.rad(70), 0, 0),
				leftHip = Vector3.new(math.rad(70), 0, 0),
				rightKnee = Vector3.new(math.rad(-94), 0, 0),
				leftKnee = Vector3.new(math.rad(-94), 0, 0),
			}, 26)
		else
			local stride = math.sin(luksongSprintClock * 17)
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

	local progress = math.clamp((geo.LaneStartX - luksongX) / (geo.LaneStartX - geo.LaneEndX), 0, 1)
	hud:updateMinigameMeter({
		label = string.format("ROUND %d  •  TINIK %.1fm", luksongRound, barHeight),
		value01 = progress,
		showNeedle = true,
		sweetSpotStart = 0.18,
		sweetSpotEnd = 0.50,
		scoreText = "Round: " .. tostring(luksongRound),
		actionText = if luksongClipped then "BONK!" elseif luksongJumped then "AIRBORNE!" else "JUMP! [SPACE]",
	})
end

local function stepHampasPalayok(dt: number, _char: Model?, hum: Humanoid, hrp: BasePart, camera: Camera?)
	local geo = GameConfig.ZoneGeometry.HampasPalayok
	if os.clock() < palayokHitStopUntil then
		-- Brief impact freeze right at peak horizontal smash contact!
		setFullBodyPose({
			waist = Vector3.new(math.rad(-24), math.rad(68), math.rad(14)),
			neck = Vector3.new(math.rad(14), math.rad(-48), 0),
			rightShoulder = Vector3.new(math.rad(92), math.rad(46), math.rad(-32)),
			leftShoulder = Vector3.new(math.rad(88), math.rad(52), math.rad(22)),
			rightHip = Vector3.new(math.rad(-26), 0, 0),
			leftHip = Vector3.new(math.rad(38), 0, 0),
			rightKnee = Vector3.new(math.rad(-48), 0, 0),
			leftKnee = Vector3.new(math.rad(-36), 0, 0),
		}, 40)
		ensureThirdPersonCamera(camera, hum, Vector3.new(1.5, 2.2, 0), dt)
		return
	end
	palayokClock += dt
	if palayokCooldown > 0 then
		palayokCooldown = math.max(0, palayokCooldown - dt)
	end
	if palayokSwingAnim > 0 then
		-- Exact 0.25s full 180° horizontal power swing follow-through
		palayokSwingAnim = math.max(0, palayokSwingAnim - dt / 0.25)
	end

	local swingSpeed = 2.4 + math.min(palayokStreak * 0.35, 2.2)
	palayokAngle = math.sin(palayokClock * swingSpeed) * 0.72
	local potVisible = palayokCooldown <= 0.05
	updatePalayokVisual(palayokAngle, potVisible)

	-- Free third-person Shift Lock aiming alongside optional arrow alignment
	local shiftLocked = isShiftLockActive()
	local steer = getHorizontalSteerInput()
	if shiftLocked and camera then
		local look = camera.CFrame.LookVector
		if look.Z > 0.15 then
			local distZ = geo.ArchCenterPos.Z - geo.PlayerPos.Z
			local aimX = (look.X / look.Z) * distZ
			palayokAimAngle = math.clamp(math.asin(math.clamp(aimX / geo.RopeLength, -0.68, 0.68)), -0.68, 0.68)
		end
	elseif steer ~= 0 then
		palayokAimAngle = math.clamp(palayokAimAngle - steer * dt * 1.4, -0.68, 0.68)
	else
		palayokAimAngle *= math.max(0, 1 - dt * 5)
	end

	local aimTargetX = geo.ArchCenterPos.X + math.sin(palayokAimAngle) * geo.RopeLength
	hrp.CFrame = hrp.CFrame:Lerp(
		CFrame.lookAt(geo.PlayerPos, Vector3.new(aimTargetX, geo.PlayerPos.Y, geo.ArchCenterPos.Z)),
		math.clamp(dt * 12, 0, 1)
	)

	if palayokStick then
		local swingYaw = palayokAimAngle - 0.9 + (1 - palayokSwingAnim) * 1.8
		local base = geo.PlayerPos + Vector3.new(0, 1.5, 1.2)
		palayokStick.CFrame = CFrame.new(base) * CFrame.Angles(0, swingYaw, 0) * CFrame.new(0, 0, 3.6)
	end

	-- Two-handed overhead baseball windup -> full 180° horizontal power swing follow-through (0.25s) with spin momentum!
	if palayokSwingAnim > 0 then
		local s = 1 - palayokSwingAnim
		local eased = 1 - (1 - s) * (1 - s) * (1 - s)
		setFullBodyPose({
			waist = Vector3.new(math.rad(20 - 46 * eased), math.rad(-45 + 180 * eased), math.rad(-10 + 28 * eased)),
			neck = Vector3.new(math.rad(14 * eased), math.rad(-68 * eased), 0),
			rightShoulder = Vector3.new(math.rad(164 - 72 * eased), math.rad(16 + 54 * eased), math.rad(-12 - 36 * eased)),
			leftShoulder = Vector3.new(math.rad(160 - 74 * eased), math.rad(-16 + 68 * eased), math.rad(12 + 24 * eased)),
			rightHip = Vector3.new(math.rad(22 - 52 * eased), 0, 0),
			leftHip = Vector3.new(math.rad(28 + 14 * eased), 0, 0),
			rightKnee = Vector3.new(math.rad(-32 - 26 * eased), 0, 0),
			leftKnee = Vector3.new(math.rad(-36), 0, 0),
		}, 34)
	else
		local breathe = math.sin(palayokClock * 4.5) * 4
		setFullBodyPose({
			waist = Vector3.new(math.rad(20 + breathe * 0.5), math.rad(-42), math.rad(-8)),
			neck = Vector3.new(math.rad(-6), math.rad(36), 0),
			rightShoulder = Vector3.new(math.rad(164 + breathe), math.rad(16), math.rad(-12)),
			leftShoulder = Vector3.new(math.rad(160 + breathe), math.rad(-16), math.rad(12)),
			rightHip = Vector3.new(math.rad(22), 0, 0),
			leftHip = Vector3.new(math.rad(28), 0, 0),
			rightKnee = Vector3.new(math.rad(-32), 0, 0),
			leftKnee = Vector3.new(math.rad(-36), 0, 0),
		}, 18)
	end

	ensureThirdPersonCamera(camera, hum, Vector3.new(1.5, 2.2, 0), dt)

	local needle01 = 0.5 + (palayokAngle / 0.72) * 0.5
	local aimCenter01 = 0.5 + (palayokAimAngle / 0.72) * 0.5
	hud:updateMinigameMeter({
		label = if shiftLocked then "SHIFT-LOCK SWING!" else "SWING ON THE STAR!",
		value01 = needle01,
		showNeedle = true,
		sweetSpotStart = math.clamp(aimCenter01 - 0.22, 0, 0.56),
		sweetSpotEnd = math.clamp(aimCenter01 + 0.22, 0.44, 1),
		scoreText = "Streak: " .. tostring(palayokStreak),
		actionText = if palayokCooldown > 0 then "NEW POT..." else "SWING! [SPACE]",
	})
end

-- ============================================================================
-- PLAZA PAD DETECTION
-- ============================================================================
local function checkPlazaPads()
	if activeGame or inTraining or isExiting then
		return
	end
	local _, _, hrp = getCharParts()
	if not hrp then
		return
	end

	local now = os.clock()
	local pos = hrp.Position

	-- Check Training Corner Pad & Personal PlotTrainer Pad (auto-enters practice training mode on step!)
	if now >= trainingCooldownUntil then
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
			local trainerModel = if myLot
				then (myLot:FindFirstChild("PlotTrainer") or myLot:FindFirstChild("PlotTrainer_" .. tostring(ownLotId)))
				else nil
			local trainerPad = if trainerModel
				then (trainerModel:FindFirstChild("TrainerPad") or trainerModel:FindFirstChild("EntryPad"))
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

	-- Check Sari-Sari Store Pad (generous ~9.5-stud horizontal radius)
	local shopPadPart = getWorldBoothPart("SariSariStore", "ShopPad")
	local shopPos = if shopPadPart then shopPadPart.Position else GameConfig.Plaza.ShopPadPos
	local sdx = pos.X - shopPos.X
	local sdz = pos.Z - shopPos.Z
	if (sdx * sdx + sdz * sdz) <= 92 and math.abs(pos.Y - shopPos.Y) < 8 then
		if now > shopPadCooldown then
			shopPadCooldown = now + 2.5
			hud:setShopOpen(true)
		end
	end

	-- Check Player's Own Residential Bahay Lot Pads (UpgradePad, CollectPad, unlocked LotPedestal_1..8)
	nearbyLotUpgrade = false
	nearbyLotCollect = false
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
			local upPad = myLot:FindFirstChild("UpgradePad")
			if upPad and upPad:IsA("BasePart") then
				local udx = pos.X - upPad.Position.X
				local udz = pos.Z - upPad.Position.Z
				if (udx * udx + udz * udz) <= 58 and math.abs(pos.Y - upPad.Position.Y) < 8 then
					nearbyLotUpgrade = true
				end
			end
			local colPad = myLot:FindFirstChild("CollectPad")
			if colPad and colPad:IsA("BasePart") then
				local cdx = pos.X - colPad.Position.X
				local cdz = pos.Z - colPad.Position.Z
				if (cdx * cdx + cdz * cdz) <= 58 and math.abs(pos.Y - colPad.Position.Y) < 8 then
					nearbyLotCollect = true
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
		hud:setPlazaPrompt(nil, "PLACE TROPHY IN YARD #" .. tostring(foundLotPedestal) .. "! [E]")
	elseif nearbyLotUpgrade and now >= padLockUntil then
		local curStage = shopState.houseStage or 1
		local nextStage = GameConfig.getBahayStage(curStage + 1)
		if nextStage then
			hud:setPlazaPrompt(nil, string.format("UPGRADE BAHAY (%s)! [E]", formatPhp(nextStage.cost)))
		else
			hud:setPlazaPrompt(nil, "MAX STAGE: FIESTA MANSION!")
		end
	elseif nearbyLotCollect and now >= padLockUntil then
		local stored = shopState.lotStoredPhp or 0
		hud:setPlazaPrompt(nil, string.format("COLLECT %s! [E]", formatPhp(stored)))
	elseif foundPedestal and shopState.equippedTrophy and now >= padLockUntil then
		hud:setPlazaPrompt(nil, "PLACE TROPHY ON PEDESTAL #" .. tostring(foundPedestal) .. "! [E]")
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
SyncData.OnClientEvent:Connect(function(data: unknown)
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
		if inTraining then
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
	if typeof(payload.unlockedGames) == "table" then
		unlockedGames = payload.unlockedGames
	end
	if typeof(payload.gameStats) == "table" then
		gameStats = payload.gameStats
	end
	if typeof(payload.displayedTrophies) == "table" then
		displayedTrophies = payload.displayedTrophies
	end
	if rangeNeedsRefresh and inOpenRange then
		updateRangeMaxBar(nil)
		local maxRangeStuds = getCurrentMaxRangeStuds()
		lastRangeHudDist = math.floor(maxRangeStuds + 0.5)
		hud:setRangeHUD(true, maxRangeStuds, if lastRangeHudZone ~= "" then lastRangeHudZone else "Rookie Meadow")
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

UnlockGame.OnClientEvent:Connect(function(data: unknown)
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

EquipBestTrophies.OnClientEvent:Connect(function(data: unknown)
	if typeof(data) ~= "table" then
		return
	end
	local res = data :: {
		ok: boolean?,
		placedCount: number?,
		maxSlots: number?,
		lotPhpPerMin: number?,
	}
	local placed = res.placedCount or 0
	local maxSlots = res.maxSlots or 2
	local rate = res.lotPhpPerMin or 0
	if res.ok and placed > 0 then
		hud:pulsePhpCounter()
		hud:showToast(
			string.format("Equipped Best Trophies (%d/%d) · +%s/min!", placed, maxSlots, formatPhp(rate)),
			GameConfig.Colors.LeafGreen
		)
	else
		hud:showToast("No trophies to equip yet! Smash a Gacha Palayok!", GameConfig.Colors.SunYellow)
	end
end)

OpenPalayok.OnClientEvent:Connect(function(data: unknown)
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

	-- 3D Palayok smash burst + FOV punch at Gacha Station
	local potPart = getWorldBoothPart("GachaStation", "GachaPalayokPot")
	local burstOrigin = if potPart then potPart.Position else (GameConfig.ZoneGeometry.GachaStation.StationPos + Vector3.new(0, 7, 0))
	spawnBurst(burstOrigin, 18, {
		GameConfig.Colors.SunYellow,
		GameConfig.Colors.FiestaRed,
		GameConfig.Colors.SkyBlue,
		GameConfig.Colors.LeafGreen,
	}, 26, 0.9, 1.3)
	spawnAirRing(burstOrigin, GameConfig.Colors.SunYellow, 2.5, 16, 0.45)
	fovPopOffset = 7.5
	hud:pulsePhpCounter()

	local revealPayload: FiestaHUD.GachaRevealPayload = {
		trophyId = (res.trophyId or "BambooSipa") :: TrophyId,
		trophyName = res.trophyName or "Fiesta Trophy",
		rarity = res.rarity or "Common",
		variantId = res.variantId or "Normal",
		variantLabel = res.variantLabel or "NORMAL",
		variantMultiplier = res.variantMultiplier or 1.0,
		phpPerMin = res.phpPerMin or 2,
		isDuplicate = res.isDuplicate == true,
		newLevel = res.newLevel or 1,
		bonusPhp = res.bonusPhp or 0,
	}
	hud:playGachaReveal(revealPayload)
end)

MythicAnnouncement.OnClientEvent:Connect(function(data: unknown)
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
	local tName = msg.trophyName or "Fiesta Trophy"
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

UpgradeBahay.OnClientEvent:Connect(function(data: unknown)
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

CollectLotIncome.OnClientEvent:Connect(function(data: unknown)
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
		hud:showToast("Gate chest is filling up! Check back soon.", GameConfig.Colors.SunYellow)
		return
	end

	-- Spawn glowing golden coins rising from CollectPad toward the player
	local _, _, hrp = getCharParts()
	local startOrigin = if hrp then (hrp.Position + Vector3.new(0, -1.5, 0)) else Vector3.new(0, 4, 0)
	if typeof(res.lotId) == "number" then
		local world = Workspace:FindFirstChild("BarangayWorld")
		local lotsRoot = if world then world:FindFirstChild("ResidentialLots") else nil
		local myLot = if lotsRoot then lotsRoot:FindFirstChild("Lot_" .. tostring(res.lotId)) else nil
		local colPad = if myLot then myLot:FindFirstChild("CollectPad") else nil
		if colPad and colPad:IsA("BasePart") then
			startOrigin = colPad.Position + Vector3.new(0, 1.0, 0)
		end
	end

	for i = 1, 10 do
		local coin = Instance.new("Part")
		coin.Name = "GateGoldCoin"
		coin.Shape = Enum.PartType.Cylinder
		coin.Size = Vector3.new(0.28, 1.1, 1.1)
		coin.Color = GameConfig.Colors.SunYellow
		coin.Material = Enum.Material.Neon
		coin.Anchored = true
		coin.CanCollide = false
		local angle = (i / 10) * math.pi * 2
		local startPos = startOrigin + Vector3.new(math.cos(angle) * 1.8, 0.2 * (i % 3), math.sin(angle) * 1.8)
		coin.CFrame = CFrame.new(startPos) * CFrame.Angles(0, angle, math.pi / 2)
		coin.Parent = vfxFolder
		Debris:AddItem(coin, 0.65)
		task.spawn(function()
			local elapsed = 0
			local dur = 0.45 + (i % 3) * 0.06
			while elapsed < dur and coin.Parent do
				local dt = RunService.RenderStepped:Wait()
				elapsed += dt
				local t = math.clamp(elapsed / dur, 0, 1)
				local _, _, curHrp = getCharParts()
				local targetPos = if curHrp then (curHrp.Position + Vector3.new(0, 1.2, 0)) else (startPos + Vector3.new(0, 6, 0))
				local arc = math.sin(t * math.pi) * 2.4
				local posNow = startPos:Lerp(targetPos, t) + Vector3.new(0, arc, 0)
				coin.CFrame = CFrame.new(posNow) * CFrame.Angles(0, angle + elapsed * 10, math.pi / 2)
			end
		end)
	end

	spawnFloatingTextCue(startOrigin + Vector3.new(0, 1.5, 0), "+" .. formatPhp(amount), GameConfig.Colors.SunYellow)
	hud:pulsePhpCounter()
	hud:showToast(string.format("Collected %s from Gate Chest!", formatPhp(amount)), GameConfig.Colors.LeafGreen)
end)

RangeHit.OnClientEvent:Connect(function(data: unknown)
	if typeof(data) ~= "table" then
		return
	end
	local res = data :: {
		ok: boolean?,
		outOfRange: boolean?,
		reward: number?,
		amount: number?,
		php: number?,
		hitPos: Vector3?,
		targetPos: Vector3?,
		zoneName: string?,
		message: string?,
	}
	local _, _, hrp = getCharParts()
	local fxPos = if typeof(res.hitPos) == "Vector3"
		then res.hitPos
		elseif typeof(res.targetPos) == "Vector3" then res.targetPos
		elseif lastRangeImpactPos then lastRangeImpactPos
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
		rangeHitStopUntil = os.clock() + 0.045
		triggerFovPop(5.5)
		spawnAirRing(fxPos, GameConfig.Colors.SunYellow, 2.0, 12.5, 0.34)
		spawnBurst(
			fxPos,
			16,
			{
				GameConfig.Colors.SunYellow,
				GameConfig.Colors.FiestaRed,
				GameConfig.Colors.SkyBlue,
				GameConfig.Colors.LeafGreen,
				GameConfig.Colors.White,
			},
			26,
			0.9,
			1.15
		)
		local reward = res.reward or res.amount or res.php or 0
		if reward > 0 then
			spawnFloatingPhpCue(fxPos, reward, GameConfig.Colors.SunYellow)
		end
		hud:pulsePhpCounter()
		if typeof(res.message) == "string" and res.message ~= "" then
			hud:showToast(res.message, GameConfig.Colors.LeafGreen)
		end
	end
end)

hud:onActionPressed(handleMinigameAction)
hud:onExitPressed(exitMinigame)
hud:onLeaveTrainingPressed(exitTraining)
hud:onTrainingBonusClicked(function()
	if inTraining then
		trainBonusVisible = false
		launchTrainingThrow(true)
	end
end)
hud:onPlazaPressed(function()
	leaveOpenRange()
	if inTraining then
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
	leaveOpenRange()
	if inTraining then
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
	if activeGame or inTraining then
		return
	end
	if nearbyLotPedestalSlot and shopState.equippedTrophy then
		local slot = nearbyLotPedestalSlot
		PlaceLotTrophy:FireServer(slot, shopState.equippedTrophy)
		hud:showToast("Placed Trophy in Yard #" .. tostring(slot) .. "!", GameConfig.Colors.LeafGreen)
	elseif nearbyLotUpgrade then
		UpgradeBahay:FireServer()
	elseif nearbyLotCollect then
		CollectLotIncome:FireServer()
	elseif nearbyPedestalIndex and shopState.equippedTrophy then
		local idx = nearbyPedestalIndex
		PlaceTrophy:FireServer(idx, shopState.equippedTrophy)
		hud:showToast("Placed Trophy on Pedestal #" .. tostring(idx) .. "!", GameConfig.Colors.LeafGreen)
	elseif nearbyGacha then
		hud:setGachaOpen(true)
	elseif nearbyGame then
		enterMinigame(nearbyGame)
	end
end

hud:onQuickPlayPressed(triggerNearbyPlazaAction)

hud:onGachaCrateClicked(function(crateId: GachaCrateId)
	OpenPalayok:FireServer(crateId)
end)

hud:onTrophyCarryClicked(function(trophyId: TrophyId)
	EquipTrophy:FireServer(trophyId)
	local def = GameConfig.getTrophy(trophyId)
	if shopState.equippedTrophy == trophyId then
		hud:showToast("Stowed " .. (if def then def.name else trophyId), GameConfig.Colors.SkyBlue)
	else
		hud:showToast("Carrying " .. (if def then def.name else trophyId) .. "!", GameConfig.Colors.SunYellow)
	end
end)

hud:onTrophyPlaceClicked(function(trophyId: TrophyId)
	if nearbyLotPedestalSlot then
		PlaceLotTrophy:FireServer(nearbyLotPedestalSlot, trophyId)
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
	PlaceTrophy:FireServer(targetIdx, trophyId)
	local def = GameConfig.getTrophy(trophyId)
	hud:showToast(
		string.format("Placed %s on Pedestal #%d!", if def then def.name else trophyId, targetIdx),
		GameConfig.Colors.LeafGreen
	)
end)

hud:onShopItemClicked(function(itemId: ShopItemId)
	local result = BuyItem:InvokeServer(itemId)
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

UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
	if gameProcessed then
		return
	end

	if inTraining then
		if input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.Backspace then
			exitTraining()
		end
	elseif activeGame then
		if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.Return then
			handleMinigameAction()
		elseif input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.Backspace then
			exitMinigame()
		end
	else
		if inOpenRange
			and not isAnyModalOpen()
			and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.Space)
		then
			rangeFireHeld = true
			triggerOpenRangeThrow()
		elseif input.KeyCode == Enum.KeyCode.E then
			triggerNearbyPlazaAction()
		elseif input.KeyCode == Enum.KeyCode.G then
			hud:setGamesOpen(not hud:isGamesOpen())
		elseif input.KeyCode == Enum.KeyCode.B then
			hud:setShopOpen(not hud:isShopOpen())
		end
	end
end)

UserInputService.InputEnded:Connect(function(input: InputObject)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.Space then
		rangeFireHeld = false
	end
end)

UserInputService.InputChanged:Connect(function(input: InputObject, gameProcessed: boolean)
	if gameProcessed or not inOpenRange or activeGame or inTraining or isAnyModalOpen() then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseWheel then
		rangeZoomTarget = math.clamp(rangeZoomTarget - input.Position.Z * 3.5, RANGE_ZOOM_MIN, RANGE_ZOOM_MAX)
	end
end)

UserInputService.TouchPinch:Connect(function(
	_touchPositions: { Vector2 },
	scale: number,
	_velocity: number,
	state: Enum.UserInputState,
	gameProcessed: boolean
)
	if gameProcessed or not inOpenRange or activeGame or inTraining or isAnyModalOpen() then
		return
	end
	if state == Enum.UserInputState.Begin then
		rangePinchStartZoom = rangeZoomTarget
	elseif state == Enum.UserInputState.Change and scale > 0.05 then
		rangeZoomTarget = math.clamp(rangePinchStartZoom / scale, RANGE_ZOOM_MIN, RANGE_ZOOM_MAX)
	end
end)

FiestaHUD.setEquipBestHandler(function()
	EquipBestTrophies:FireServer()
end)
updateEquipBestVisibility(nil)

	local function alignSpawnCameraToBoulevard(char: Model)
		if activeGame or inTraining then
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
		if activeGame or inTraining then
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
					if activeGame or inTraining or char.Parent == nil then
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
		leaveOpenRange()
		cachedRig = nil
		resetCharacterPose(char, true)
		task.spawn(alignSpawnCameraToBoulevard, char)
	end)
	localPlayer:GetAttributeChangedSignal("ClaimedLot"):Connect(function()
		if localPlayer.Character and not activeGame and not inTraining then
			task.spawn(alignSpawnCameraToBoulevard, localPlayer.Character)
		end
	end)
	if localPlayer.Character then
		task.spawn(alignSpawnCameraToBoulevard, localPlayer.Character)
	end

	-- =========================================================================
	-- GATE TELEPORTER PAD WIRING & GOLDEN TELEPORT FLASH OVERLAY
	-- =========================================================================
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
	local function playGoldenTeleportFlash()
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

	local TELEPORT_DEBOUNCE_SEC = 1.5
	local lastTeleporterWarpAt = 0

	local function warpToArena()
		local now = os.clock()
		if (now - lastTeleporterWarpAt) < TELEPORT_DEBOUNCE_SEC then
			return
		end
		lastTeleporterWarpAt = now

		leaveOpenRange()
		if inTraining then
			exitTraining()
		end
		if activeGame then
			exitMinigame()
		end
		resetCharacterPose(localPlayer.Character)

		local _, hum, hrp = getCharParts()
		if not hrp then
			return
		end

		local warpCF = GameConfig.Environment.ArenaWarpCFrame
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
		hrp.CFrame = warpCF

		local camera = Workspace.CurrentCamera
		if camera and hum then
			local pos = warpCF.Position
			local forward = warpCF.LookVector
			local camPos = pos - forward * 14 + Vector3.new(0, 5.5, 0)
			frameInitialThirdPersonCamera(
				camera,
				hum,
				Vector3.zero,
				CFrame.lookAt(camPos, pos + forward * 12 + Vector3.new(0, 1.5, 0))
			)
		end

		playGoldenTeleportFlash()
		spawnAirRing(warpCF.Position, GameConfig.Colors.SunYellow, 2.5, 14, 0.42)
		hud:showToast("Warped to Fiesta Arena!", GameConfig.Colors.SunYellow)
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
		leaveOpenRange()
		if inTraining then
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
			local camPos = pos - forward * 14 + Vector3.new(0, 5.5, 0)
			frameInitialThirdPersonCamera(
				camera,
				hum,
				Vector3.zero,
				CFrame.lookAt(camPos, pos + forward * 12 + Vector3.new(0, 1.5, 0))
			)
		end

		playGoldenTeleportFlash()
		spawnAirRing(targetCF.Position, GameConfig.Colors.SunYellow, 2.5, 14, 0.42)
		hud:showToast("Warped to " .. (label or waypointId) .. "!", GameConfig.Colors.SunYellow)
	end

	-- Wire HUD callbacks (supports both module-level FiestaHUD.set* and instance hud:set*)
	local hudModuleAny = FiestaHUD :: any
	local hudInstAny = hud :: any

	-- [TEMP QA TEST HELPER - REMOVE BEFORE RELEASE]
	local function handleAddInfiniteMoney()
		AddInfiniteMoney:FireServer()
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
		UnlockGame:FireServer(gameId)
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

	-- Re-bind game selector so selecting OpenRange teleports cleanly to the Open Fiesta Range
	hud:onGameSelected(function(id: MinigameId)
		local idStr = id :: string
		if idStr == "OpenRange" then
			teleportToMapWaypoint("OpenRange")
			return
		end
		if activeGame then
			exitMinigame()
		end
		enterMinigame(id)
	end)

	local wiredTeleporterPads: { [BasePart]: boolean } = {}
	local wiredTeleporterPrompts: { [ProximityPrompt]: boolean } = {}

	local function isLotTeleporterModel(inst: Instance): boolean
		if inst:GetAttribute("IsLotTeleporter") == true then
			return true
		end
		if inst:IsA("Model") and string.match(inst.Name, "^LotTeleporter_%d+$") ~= nil then
			return true
		end
		return false
	end

	local function isDescendantOfLotTeleporter(inst: Instance): boolean
		local current: Instance? = inst.Parent
		while current and current ~= Workspace do
			if isLotTeleporterModel(current) then
				return true
			end
			current = current.Parent
		end
		return false
	end

	local function wireTeleporterPad(pad: BasePart)
		if wiredTeleporterPads[pad] then
			return
		end
		wiredTeleporterPads[pad] = true
		pad.Touched:Connect(function(hit: BasePart)
			local char = localPlayer.Character
			if not char or not hit:IsDescendantOf(char) then
				return
			end
			warpToArena()
		end)
		pad.Destroying:Connect(function()
			wiredTeleporterPads[pad] = nil
		end)
	end

	local function wireTeleporterPrompt(prompt: ProximityPrompt)
		if wiredTeleporterPrompts[prompt] then
			return
		end
		wiredTeleporterPrompts[prompt] = true
		prompt.Triggered:Connect(function(triggeringPlayer: Player)
			if triggeringPlayer ~= localPlayer then
				return
			end
			warpToArena()
		end)
		prompt.Destroying:Connect(function()
			wiredTeleporterPrompts[prompt] = nil
		end)
	end

	local function tryWireTeleporterInstance(inst: Instance)
		if isLotTeleporterModel(inst) then
			for _, desc in ipairs(inst:GetDescendants()) do
				if desc:IsA("BasePart") and desc.Name == "TeleporterPad" then
					wireTeleporterPad(desc)
				elseif desc:IsA("ProximityPrompt") and desc.Name == "TeleporterPrompt" then
					wireTeleporterPrompt(desc)
				end
			end
		elseif inst:IsA("BasePart") and inst.Name == "TeleporterPad" and isDescendantOfLotTeleporter(inst) then
			wireTeleporterPad(inst)
		elseif inst:IsA("ProximityPrompt") and inst.Name == "TeleporterPrompt" and isDescendantOfLotTeleporter(inst) then
			wireTeleporterPrompt(inst)
		end
	end

	for _, desc in ipairs(Workspace:GetDescendants()) do
		tryWireTeleporterInstance(desc)
	end
	Workspace.DescendantAdded:Connect(tryWireTeleporterInstance)

	-- =========================================================================
	-- AUTO-ADVANCING CLASSICAL LOBBY MUSIC PLAYLIST & MUTE TOGGLE WIRING
	-- =========================================================================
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

	RunService.Stepped:Connect(function(_elapsed: number, dt: number)
		stepFullBodyAnimator(math.min(dt, 0.05))
	end)

	RunService.RenderStepped:Connect(function(dt: number)
		local clampedDt = math.min(dt, 0.05)
		if inTraining then
			local char, hum, hrp = getCharParts()
			if not hum or not hrp then
				exitTraining()
				return
			end
			stepTraining(clampedDt, char, hum, hrp, Workspace.CurrentCamera)
			return
		end

		if not activeGame then
			if os.clock() < rangeHitStopUntil then
				return
			end
			checkPlazaPads()
			local char, _, hrp = getCharParts()
			if hrp then
				stepOpenRange(clampedDt, char, hrp)
			elseif inOpenRange then
				leaveOpenRange()
			end
			-- Compact two-handed Carry Pose while holding an equipped Fiesta Trophy in the plaza
			local carryingNow = shopState.equippedTrophy ~= nil
			if rangeThrowPoseUntil == 0 then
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
				if cam then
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
