--!strict
--[=[
	FiestaController.client.luau
	Client hub & minigame controller for the Barangay Fiesta Hub ("Laro ng Lahi"):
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
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local localPlayer = Players.LocalPlayer
if not localPlayer then
	return
end

local GameConfig = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("GameConfig"))
local FiestaHUD = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("FiestaHUD"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local AwardBarya = Remotes:WaitForChild("AwardBarya") :: RemoteEvent
local BuyItem = Remotes:WaitForChild("BuyItem") :: RemoteFunction
local SyncData = Remotes:WaitForChild("SyncData") :: RemoteEvent

type MinigameId = GameConfig.MinigameId
type ShopItemId = GameConfig.ShopItemId

local playerGui = localPlayer:WaitForChild("PlayerGui")
for _, oldName in ipairs({ "BarangayFiestaHUD", "ApexLaunchHUD" }) do
	local old = playerGui:FindFirstChild(oldName)
	if old then
		old:Destroy()
	end
end
local hud = FiestaHUD.new(playerGui)

-- Synced player economy & cosmetics state
local shopState: FiestaHUD.ShopState = {
	barya = GameConfig.StarterBarya,
	owned = {},
	equipped = {},
}
hud:updateShopState(shopState)

-- Hub & active minigame state
local activeGame: MinigameId? = nil
local nearbyGame: MinigameId? = nil
local padLockUntil = 0
local shopPadCooldown = 0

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

-- Temporary client VFX folder for flying tsinelas, confetti, shards, sticks
local vfxFolder = Instance.new("Folder")
vfxFolder.Name = "FiestaClientVFX"
vfxFolder.Parent = Workspace

-- Per-minigame runtime state
local paloHeight = 0
local paloVel = 0
local paloWins = 0
local paloCelebrating = false

local tumbangStage: "Aim" | "Power" | "Flying" | "Resetting" = "Aim"
local tumbangClock = 0
local tumbangAim01 = 0.5
local tumbangManualAim = false
local tumbangPower01 = 0.5
local tumbangStreak = 0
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

local palayokClock = 0
local palayokStreak = 0
local palayokAngle = 0
local palayokAimAngle = 0
local palayokCooldown = 0
local palayokSwingAnim = 0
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

local function spawnBurst(origin: Vector3, count: number, colors: { Color3 }, speed: number)
	for i = 1, count do
		local piece = Instance.new("Part")
		piece.Name = "FiestaBurst"
		piece.Size = Vector3.new(0.85, 0.85, 0.85)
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
		Debris:AddItem(piece, 1.4)
	end
end

local function spawnAirRing(origin: Vector3, color: Color3, startDiameter: number, endDiameter: number)
	local ring = Instance.new("Part")
	ring.Name = "FiestaAirRing"
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.35, startDiameter, startDiameter)
	ring.Color = color
	ring.Material = Enum.Material.Neon
	ring.Transparency = 0.2
	ring.Anchored = true
	ring.CanCollide = false
	ring.CFrame = CFrame.new(origin) * CFrame.Angles(0, 0, math.pi / 2)
	ring.Parent = vfxFolder
	Debris:AddItem(ring, 0.45)

	task.spawn(function()
		local elapsed = 0
		local duration = 0.38
		while elapsed < duration and ring.Parent do
			local dt = RunService.RenderStepped:Wait()
			elapsed += dt
			local t = math.clamp(elapsed / duration, 0, 1)
			local d = startDiameter + (endDiameter - startDiameter) * t
			ring.Size = Vector3.new(0.35, d, d)
			ring.Transparency = 0.2 + t * 0.8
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
	local bar = getWorldBoothPart("LuksongTinik", "JumpBar")
	if bar then
		local geo = GameConfig.ZoneGeometry.LuksongTinik
		local h = geo.BaseBarHeight + (luksongRound - 1) * geo.BarRisePerRound
		bar.CFrame = CFrame.new(geo.BarX, GameConfig.Plaza.FloorTopY + h, geo.LaneZ)
		bar.Color = GameConfig.Colors.LeafGreen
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

local function awardPlayerBarya(minigameId: MinigameId, amount: number, toastPrefix: string?, streakCount: number?)
	local rarity = if streakCount and streakCount >= 1 then GameConfig.rollBonusRarity(streakCount) else nil
	local finalAmount = if rarity then math.floor(amount * rarity.multiplier + 0.5) else amount

	AwardBarya:FireServer(minigameId, finalAmount)
	local displayAmount = if shopState.owned["GoldenTsinelas"] then math.floor(finalAmount * 1.15 + 0.5) else finalAmount

	if rarity then
		local rarityText = string.format("%s  +%d Php!", rarity.announcement, displayAmount)
		hud:showToast(rarityText, rarity.color)
	else
		local text = if toastPrefix
			then string.format("%s  +%d Php!", toastPrefix, displayAmount)
			else string.format("+%d Php!", displayAmount)
		hud:showToast(text, GameConfig.Colors.SunYellow)
	end
end

-- ============================================================================
-- ENTER / EXIT MINIGAMES
-- ============================================================================
local function exitMinigame()
	if not activeGame then
		return
	end

	local exitingId = activeGame
	activeGame = nil
	padLockUntil = os.clock() + 1.8
	fovPopOffset = 0
	paloHeight = 0
	paloVel = 0
	paloCelebrating = false

	clearClientVFX()
	resetTinCanTransform()
	luksongRound = 1
	updateLuksongBarHeight()
	updatePalayokVisual(0, true)

	local _, hum, hrp = getCharParts()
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
			hum.CameraOffset = saved.cameraOffset
		else
			hum.WalkSpeed = if shopState.equipped["TurboBoots"] then 24 else 16
			hum.JumpPower = 50
			hum.JumpHeight = 7.2
			hum.AutoRotate = true
			hum.CameraOffset = Vector3.zero
		end
	end

	if hrp then
		hrp.Anchored = false
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero

		-- Step player slightly back toward the plaza center so they aren't still on the entry pad
		local def = GameConfig.Minigames[exitingId]
		local toCenter = (GameConfig.Plaza.SpawnPos - def.entryPadPos)
		local flatDir = Vector3.new(toCenter.X, 0, toCenter.Z)
		local exitPos = def.entryPadPos + (if flatDir.Magnitude > 0.1 then flatDir.Unit * 10 else Vector3.zero)
		hrp.CFrame = CFrame.new(exitPos.X, GameConfig.Plaza.FloorTopY + 3.5, exitPos.Z)
	end

	local camera = Workspace.CurrentCamera
	if camera then
		camera.CameraType = Enum.CameraType.Custom
		if hum then
			camera.CameraSubject = hum
		end
		camera.FieldOfView = DEFAULT_FOV
	end

	hud:exitMinigameUI()
end

local function enterMinigame(id: MinigameId)
	if activeGame then
		return
	end
	local _, hum, hrp = getCharParts()
	if not hum or not hrp then
		return
	end

	-- Verify physical 3D Palo Sebo pole, summit flag, and entry pad exist before starting
	local verifiedPaloPole: BasePart? = nil
	if id == "PaloSebo" then
		verifiedPaloPole = verifyPaloSeboBooth()
		if not verifiedPaloPole then
			hud:showToast("Palo Sebo is still loading! Try again!", GameConfig.Colors.FiestaRed)
			return
		end
	end

	local def = GameConfig.Minigames[id]
	activeGame = id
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

	hud:enterMinigameUI(def)

	local camera = Workspace.CurrentCamera

	if id == "PaloSebo" then
		paloHeight = 0
		paloVel = 0
		paloWins = 0
		paloCelebrating = false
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
		tumbangAim01 = 0.5
		tumbangManualAim = false
		tumbangPower01 = 0.5
		tumbangStreak = 0
		resetTinCanTransform()

		local geo = GameConfig.ZoneGeometry.TumbangPreso
		hrp.CFrame = CFrame.lookAt(Vector3.new(geo.ThrowLineX - 2, 5, 0), geo.CanBasePos + Vector3.new(0, 3, 0))
		frameInitialThirdPersonCamera(
			camera,
			hum,
			Vector3.new(1.8, 1.8, 0),
			CFrame.lookAt(Vector3.new(geo.ThrowLineX - 13, 10.5, 4.5), geo.CanBasePos + Vector3.new(-4, 3.2, 0))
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
		triggerFovPop(3.2)
		local poleBase = Vector3.new(pole.Position.X, pole.Position.Y - pole.Size.X * 0.5, pole.Position.Z)
		local sparkOrigin = poleBase + Vector3.new(0, 3.0 + paloHeight, 1.0)
		spawnBurst(sparkOrigin, 6, { GameConfig.Colors.SunYellow, Color3.fromRGB(255, 148, 36), GameConfig.Colors.White }, 11)
	elseif activeGame == "TumbangPreso" then
		if tumbangStage == "Aim" then
			tumbangStage = "Power"
			tumbangClock = 0
		elseif tumbangStage == "Power" then
			tumbangStage = "Flying"
			tumbangFlightT = 0
			triggerFovPop(5.5)
			if tumbangArrow then
				tumbangArrow.Transparency = 1
			end

			local geo = GameConfig.ZoneGeometry.TumbangPreso
			local lateralZ = (tumbangAim01 - 0.5) * 14 -- forgiving [-7 .. +7] studs
			local distX = 16 + tumbangPower01 * 16 -- forgiving [16 .. 32] studs (can is 24 studs away)
			tumbangStartPos = Vector3.new(geo.ThrowLineX, 5.2, 0)
			tumbangEndPos = Vector3.new(geo.ThrowLineX + distX, 2.5, lateralZ)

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

			-- Bright comet trail behind the flying Tsinelas
			local att0 = Instance.new("Attachment")
			att0.Position = Vector3.new(0, 0.25, -0.65)
			att0.Parent = slipper
			local att1 = Instance.new("Attachment")
			att1.Position = Vector3.new(0, -0.25, 0.65)
			att1.Parent = slipper
			local trail = Instance.new("Trail")
			trail.Attachment0 = att0
			trail.Attachment1 = att1
			trail.Lifetime = 0.42
			trail.LightEmission = 1
			trail.Color = ColorSequence.new(
				if isGold then GameConfig.Colors.SunYellow else GameConfig.Colors.SkyBlue,
				GameConfig.Colors.White
			)
			trail.Transparency = NumberSequence.new(0.05, 1)
			trail.Parent = slipper

			tumbangSlipper = slipper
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
		palayokCooldown = 0.85
		palayokSwingAnim = 1.0
		triggerFovPop(4.5)

		local geo = GameConfig.ZoneGeometry.HampasPalayok
		local pivot = geo.ArchCenterPos + Vector3.new(0, geo.ArchHeight, 0)
		local potPos = pivot + Vector3.new(math.sin(palayokAngle) * geo.RopeLength, -math.cos(palayokAngle) * geo.RopeLength, 0)

		-- Exaggerated bamboo swing wind burst
		spawnBurst(geo.PlayerPos + Vector3.new(0, 2.2, 3.8), 6, { GameConfig.Colors.Cream, GameConfig.Colors.SunYellow }, 14)

		-- Wide, forgiving sweet spot
		if math.abs(palayokAngle - palayokAimAngle) <= 0.34 then
			palayokStreak += 1
			triggerFovPop(8.5)
			updatePalayokVisual(palayokAngle, false)
			spawnAirRing(potPos, GameConfig.Colors.SunYellow, 2.5, 13.0)
			spawnBurst(potPos, 22, {
				Color3.fromRGB(194, 96, 46),
				GameConfig.Colors.SunYellow,
				GameConfig.Colors.FiestaRed,
				GameConfig.Colors.SkyBlue,
				GameConfig.Colors.LeafGreen,
			}, 30)

			local reward = GameConfig.Minigames.HampasPalayok.baseReward + (palayokStreak - 1) * 14
			awardPlayerBarya("HampasPalayok", reward, "SMASH! x" .. tostring(palayokStreak), palayokStreak)
		else
			palayokStreak = 0
			hud:showToast("WHOOSH! AIM & SWING ON THE POT!", GameConfig.Colors.FiestaRed)
		end
	end
end

-- ============================================================================
-- PER-FRAME MINIGAME UPDATES
-- ============================================================================
local function stepPaloSebo(dt: number, hum: Humanoid, hrp: BasePart, camera: Camera?)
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
			awardPlayerBarya("PaloSebo", GameConfig.Minigames.PaloSebo.baseReward + (paloWins - 1) * 10, "SUMMIT REACHED!", paloWins)

			task.delay(1.2, function()
				if activeGame == "PaloSebo" then
					paloHeight = 0
					paloVel = 0
					paloCelebrating = false
					triggerFovPop(-4.0)
				end
			end)
		end
	end

	local charPos = poleBase + Vector3.new(0, 3.0 + paloHeight, 1.65)
	hrp.CFrame = CFrame.lookAt(charPos, poleBase + Vector3.new(0, 3.0 + paloHeight, 0))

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

local function stepTumbangPreso(dt: number, hum: Humanoid, hrp: BasePart, camera: Camera?)
	local geo = GameConfig.ZoneGeometry.TumbangPreso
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

	if tumbangStage == "Aim" then
		if shiftLocked and camera then
			local look = camera.CFrame.LookVector
			if look.X > 0.15 then
				local lateralZ = math.clamp((look.Z / look.X) * (geo.CanBasePos.X - geo.ThrowLineX), -8, 8)
				tumbangAim01 = math.clamp(0.5 + lateralZ / 16, 0, 1)
			end
		elseif steer ~= 0 then
			tumbangManualAim = true
			tumbangAim01 = math.clamp(tumbangAim01 + steer * dt * 0.85, 0, 1)
		elseif not tumbangManualAim then
			tumbangAim01 = 0.5 + 0.5 * math.sin(tumbangClock * 2.8)
		end

		local lateralZ = (tumbangAim01 - 0.5) * 16
		local playerStandPos = Vector3.new(geo.ThrowLineX - 2, 5, 0)
		local targetFlat = Vector3.new(geo.CanBasePos.X, 5, lateralZ)
		hrp.CFrame = hrp.CFrame:Lerp(CFrame.lookAt(playerStandPos, targetFlat), math.clamp(dt * 12, 0, 1))

		if tumbangArrow then
			tumbangArrow.Transparency = 0
			local origin = Vector3.new(geo.ThrowLineX + 2.5, 4.2, 0)
			local target = Vector3.new(geo.CanBasePos.X, 4.2, lateralZ)
			tumbangArrow.CFrame = CFrame.lookAt(origin, target)
		end
		hud:updateMinigameMeter({
			label = if shiftLocked then "SHIFT-LOCK AIM" else "AIM LEFT / RIGHT",
			value01 = tumbangAim01,
			showNeedle = true,
			sweetSpotStart = 0.34,
			sweetSpotEnd = 0.66,
			scoreText = "Streak: " .. tostring(tumbangStreak),
			actionText = "LOCK AIM! [SPACE]",
		})
	elseif tumbangStage == "Power" then
		-- Allow fine aim adjustments with Shift Lock or arrow keys while timing throw power
		if shiftLocked and camera then
			local look = camera.CFrame.LookVector
			if look.X > 0.15 then
				local lateralZ = math.clamp((look.Z / look.X) * (geo.CanBasePos.X - geo.ThrowLineX), -8, 8)
				tumbangAim01 = math.clamp(0.5 + lateralZ / 16, 0, 1)
			end
		elseif steer ~= 0 then
			tumbangAim01 = math.clamp(tumbangAim01 + steer * dt * 0.65, 0, 1)
		end

		local lateralZ = (tumbangAim01 - 0.5) * 16
		local playerStandPos = Vector3.new(geo.ThrowLineX - 2, 5, 0)
		hrp.CFrame = hrp.CFrame:Lerp(
			CFrame.lookAt(playerStandPos, Vector3.new(geo.CanBasePos.X, 5, lateralZ)),
			math.clamp(dt * 12, 0, 1)
		)
		if tumbangArrow then
			tumbangArrow.Transparency = 0
			tumbangArrow.CFrame = CFrame.lookAt(
				Vector3.new(geo.ThrowLineX + 2.5, 4.2, 0),
				Vector3.new(geo.CanBasePos.X, 4.2, lateralZ)
			)
		end

		tumbangPower01 = 0.5 - 0.5 * math.cos(tumbangClock * 3.4)
		hud:updateMinigameMeter({
			label = "THROW POWER",
			value01 = tumbangPower01,
			showNeedle = true,
			sweetSpotStart = 0.36,
			sweetSpotEnd = 0.76,
			scoreText = "Streak: " .. tostring(tumbangStreak),
			actionText = "THROW TSINELAS! [SPACE]",
		})
	elseif tumbangStage == "Flying" then
		tumbangFlightT += dt * 1.9
		local t = math.clamp(tumbangFlightT, 0, 1)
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

			if hitDist <= 6.2 then
				tumbangStreak += 1
				triggerFovPop(9.0)
				tumbangCanTumbling = true
				tumbangCanPos = canCenter
				tumbangCanVel = Vector3.new(26, 20, (tumbangAim01 - 0.5) * 16)
				tumbangCanRot = Vector3.zero
				spawnAirRing(canCenter, GameConfig.Colors.SkyBlue, 2.0, 12.0)
				spawnBurst(canCenter, 20, { GameConfig.Colors.SunYellow, GameConfig.Colors.SkyBlue, GameConfig.Colors.FiestaRed, GameConfig.Colors.White }, 24)

				local reward = GameConfig.Minigames.TumbangPreso.baseReward + (tumbangStreak - 1) * 8
				awardPlayerBarya("TumbangPreso", reward, "CAN HIT! x" .. tostring(tumbangStreak), tumbangStreak)
			else
				tumbangStreak = 0
				hud:showToast("MISSED THE CAN! TRY AGAIN!", GameConfig.Colors.FiestaRed)
			end

			task.delay(1.0, function()
				if activeGame == "TumbangPreso" then
					if tumbangSlipper then
						tumbangSlipper:Destroy()
						tumbangSlipper = nil
					end
					resetTinCanTransform()
					tumbangStage = "Aim"
					tumbangManualAim = false
					tumbangClock = 0
				end
			end)
		end
	end

	ensureThirdPersonCamera(camera, hum, Vector3.new(1.8, 1.8, 0), dt)
end

local function stepLuksongTinik(dt: number, hum: Humanoid, hrp: BasePart, camera: Camera?)
	local geo = GameConfig.ZoneGeometry.LuksongTinik
	local barHeight = geo.BaseBarHeight + (luksongRound - 1) * geo.BarRisePerRound

	if not luksongPaused then
		local runSpeed = 16 + math.min(luksongRound * 1.4, 10)
		local prevX = luksongX
		luksongX -= runSpeed * dt

		if luksongJumped then
			luksongVy -= 50 * dt
			luksongY += luksongVy * dt
			if luksongY <= 0 then
				luksongY = 0
				luksongVy = 0
			end
		end

		-- Check crossing the hurdle bar at geo.BarX (forgiving clearance!)
		if prevX > geo.BarX and luksongX <= geo.BarX then
			if luksongY >= barHeight - 1.35 then
				luksongClearedThisRun = true
				triggerFovPop(8.5)
				local bar = getWorldBoothPart("LuksongTinik", "JumpBar")
				if bar then
					bar.Color = GameConfig.Colors.SunYellow
				end
				local clearPos = Vector3.new(geo.BarX, GameConfig.Plaza.FloorTopY + barHeight, 0)
				spawnAirRing(clearPos, GameConfig.Colors.LeafGreen, 2.5, 13.0)
				spawnBurst(clearPos, 16, {
					GameConfig.Colors.LeafGreen,
					GameConfig.Colors.SunYellow,
					GameConfig.Colors.SkyBlue,
				}, 20)
				local reward = GameConfig.Minigames.LuksongTinik.baseReward + luksongRound * 15
				awardPlayerBarya("LuksongTinik", reward, "ROUND " .. tostring(luksongRound) .. " CLEARED!", luksongRound)
			else
				luksongPaused = true
				luksongRound = 1
				triggerFovPop(-4.5)
				hud:showToast("CLIPPED THE BAR! TRY AGAIN!", GameConfig.Colors.FiestaRed)
				task.delay(1.0, function()
					if activeGame == "LuksongTinik" then
						luksongX = geo.LaneStartX
						luksongY = 0
						luksongVy = 0
						luksongJumped = false
						luksongClearedThisRun = false
						luksongPaused = false
						updateLuksongBarHeight()
						triggerFovPop(-2.5)
					end
				end)
			end
		end

		-- End of lane -> advance to next taller round!
		if luksongX <= geo.LaneEndX and not luksongPaused then
			luksongPaused = true
			if luksongClearedThisRun then
				luksongRound += 1
			end
			task.delay(0.45, function()
				if activeGame == "LuksongTinik" then
					luksongX = geo.LaneStartX
					luksongY = 0
					luksongVy = 0
					luksongJumped = false
					luksongClearedThisRun = false
					luksongPaused = false
					updateLuksongBarHeight()
					triggerFovPop(-2.5)
				end
			end)
		end
	end

	local pos = Vector3.new(luksongX, GameConfig.Plaza.FloorTopY + 3.0 + luksongY, geo.LaneZ)
	hrp.CFrame = CFrame.lookAt(pos, Vector3.new(geo.LaneEndX - 10, pos.Y, geo.LaneZ))

	local desiredOffset = Vector3.new(0, 2.2 + barHeight * 0.25, 2.5)
	ensureThirdPersonCamera(camera, hum, desiredOffset, dt)

	local progress = math.clamp((geo.LaneStartX - luksongX) / (geo.LaneStartX - geo.LaneEndX), 0, 1)
	hud:updateMinigameMeter({
		label = string.format("ROUND %d  •  BAR %.1fm", luksongRound, barHeight),
		value01 = progress,
		showNeedle = true,
		sweetSpotStart = 0.18,
		sweetSpotEnd = 0.50,
		scoreText = "Round: " .. tostring(luksongRound),
		actionText = if luksongJumped then "AIRBORNE!" else "JUMP! [SPACE]",
	})
end

local function stepHampasPalayok(dt: number, hum: Humanoid, hrp: BasePart, camera: Camera?)
	local geo = GameConfig.ZoneGeometry.HampasPalayok
	palayokClock += dt
	if palayokCooldown > 0 then
		palayokCooldown = math.max(0, palayokCooldown - dt)
	end
	if palayokSwingAnim > 0 then
		palayokSwingAnim = math.max(0, palayokSwingAnim - dt * 3.5)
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
	if activeGame then
		return
	end
	local _, _, hrp = getCharParts()
	if not hrp then
		return
	end

	local now = os.clock()
	local pos = hrp.Position

	-- Check Sari-Sari Store Pad
	local shopPos = GameConfig.Plaza.ShopPadPos
	local sdx = pos.X - shopPos.X
	local sdz = pos.Z - shopPos.Z
	if (sdx * sdx + sdz * sdz) <= 22 and math.abs(pos.Y - shopPos.Y) < 6 then
		if now > shopPadCooldown then
			shopPadCooldown = now + 2.5
			hud:setShopOpen(true)
		end
	end

	-- Check 4 Minigame Entry Pads (NO auto-start: show chunky PLAY button or press E)
	local closestNearby: MinigameId? = nil
	local closestDistSq = 180
	for _, id in ipairs(GameConfig.MinigameOrder) do
		local def = GameConfig.Minigames[id]
		local dx = pos.X - def.entryPadPos.X
		local dz = pos.Z - def.entryPadPos.Z
		local distSq = dx * dx + dz * dz

		if distSq <= closestDistSq and math.abs(pos.Y - def.entryPadPos.Y) < 8 then
			closestDistSq = distSq
			closestNearby = id
		end
	end

	nearbyGame = closestNearby
	if closestNearby and now >= padLockUntil then
		local def = GameConfig.Minigames[closestNearby]
		hud:setPlazaPrompt(nil, "PLAY " .. def.title .. "! [E]")
	else
		hud:setPlazaPrompt(nil, nil)
	end
end

-- ============================================================================
-- WIRING: REMOTES, HUD, INPUT, RENDER LOOP
-- ============================================================================
SyncData.OnClientEvent:Connect(function(data: unknown)
	if typeof(data) ~= "table" then
		return
	end
	local payload = data :: { barya: number?, owned: { [string]: boolean }?, equipped: { [string]: boolean }? }
	if typeof(payload.barya) == "number" then
		shopState.barya = payload.barya
	end
	if typeof(payload.owned) == "table" then
		shopState.owned = payload.owned
	end
	if typeof(payload.equipped) == "table" then
		shopState.equipped = payload.equipped
	end
	hud:updateShopState(shopState)
end)

hud:onActionPressed(handleMinigameAction)
hud:onExitPressed(exitMinigame)
hud:onQuickPlayPressed(function()
	if nearbyGame and not activeGame then
		enterMinigame(nearbyGame)
	end
end)

hud:onGameSelected(function(id: MinigameId)
	if activeGame then
		exitMinigame()
	end
	enterMinigame(id)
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
		hud:updateShopState(shopState)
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

	if activeGame then
		if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.Return then
			handleMinigameAction()
		elseif input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.Backspace then
			exitMinigame()
		end
	else
		if input.KeyCode == Enum.KeyCode.E and nearbyGame then
			enterMinigame(nearbyGame)
		elseif input.KeyCode == Enum.KeyCode.G then
			hud:setGamesOpen(not hud:isGamesOpen())
		elseif input.KeyCode == Enum.KeyCode.B then
			hud:setShopOpen(not hud:isShopOpen())
		end
	end
end)

RunService.RenderStepped:Connect(function(dt: number)
	local clampedDt = math.min(dt, 0.05)
	if not activeGame then
		checkPlazaPads()
		return
	end

	local _, hum, hrp = getCharParts()
	if not hum or not hrp then
		exitMinigame()
		return
	end

	local camera = Workspace.CurrentCamera
	if activeGame == "PaloSebo" then
		stepPaloSebo(clampedDt, hum, hrp, camera)
	elseif activeGame == "TumbangPreso" then
		stepTumbangPreso(clampedDt, hum, hrp, camera)
	elseif activeGame == "LuksongTinik" then
		stepLuksongTinik(clampedDt, hum, hrp, camera)
	elseif activeGame == "HampasPalayok" then
		stepHampasPalayok(clampedDt, hum, hrp, camera)
	end
end)
